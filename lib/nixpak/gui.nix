{
  config,
  lib,
  sloth,
  ...
}:
let
  inherit (config.flatpak) appId;
  runtime = path: sloth.concat' sloth.runtimeDir path;
in
{
  # 程式只看得到過濾後的 D-Bus 代理:systemd 使用者服務、鑰匙圈等未列出的
  # 服務都碰不到,否則沙箱內的程式可以請 systemd 在外面執行指令。
  dbus.policies = {
    ${appId} = "own";
    "${appId}.*" = "own";
    "org.freedesktop.DBus" = "talk";
    "ca.desrt.dconf" = "talk";
    "org.freedesktop.Notifications" = "talk";
    "org.kde.StatusNotifierWatcher" = "talk";
    # 檔案選擇器、開啟連結、深淺色設定都經過 portal;截圖、相機這類敏感操作
    # 由 portal 詢問使用者。
    "org.freedesktop.portal.Desktop" = "talk";
    "org.freedesktop.portal.Documents" = "talk";
    "org.freedesktop.portal.Fcitx" = "talk";
    "org.freedesktop.portal.Fcitx.*" = "talk";
    "org.a11y.Bus" = "see";
  }
  # 系統匣圖示以 StatusNotifierItem-<PID>-<n> 註冊,沙箱內的 PID 很小。
  // lib.listToAttrs (
    map (pid: lib.nameValuePair "org.kde.StatusNotifierItem-${toString pid}-1" "own") (lib.range 2 29)
  );

  gpu.enable = true;

  bubblewrap = {
    network = lib.mkDefault false;

    # 不與啟動器共用 session 或行程樹:避免 TIOCSTI 注入,啟動器結束時
    # 沙箱內的行程也一起消失。
    newSession = true;
    dieWithParent = true;

    # 只帶程式需要的環境變數;host 的 PATH、DISPLAY、SSH/GPG agent 與
    # D-Bus 位址都不進沙箱。locale、TZ 與 Qt 主題變數由 session 傳入。
    clearEnv = true;
    env = {
      HOME = sloth.homeDir;
      USER = sloth.env "USER";
      XDG_RUNTIME_DIR = sloth.env "XDG_RUNTIME_DIR";
      XDG_CACHE_HOME = sloth.xdgCacheHome;
      XDG_CONFIG_HOME = sloth.xdgConfigHome;
      XDG_DATA_HOME = sloth.xdgDataHome;
      XDG_STATE_HOME = sloth.xdgStateHome;
      XDG_SESSION_TYPE = "wayland";
      XDG_CURRENT_DESKTOP = sloth.envOr "XDG_CURRENT_DESKTOP" "niri";
      WAYLAND_DISPLAY = sloth.envOr "WAYLAND_DISPLAY" "wayland-0";
      # 沙箱裡沒有 X11 socket,Qt 只能走 Wayland。
      QT_QPA_PLATFORM = "wayland";
      # Chromium 系包裝器靠這個變數加 Wayland 旗標;沙箱沒有 X11 socket。
      NIXOS_OZONE_WL = "1";
      # 檔案選擇器與開啟連結走 portal,不直接碰 host 的 xdg-open。
      GTK_USE_PORTAL = "1";
      NIXOS_XDG_OPEN_USE_PORTAL = "1";
      # gui.nix 綁定 host 的 /etc/fonts,沿用同一份 fontconfig。
      FONTCONFIG_FILE = "/etc/fonts/fonts.conf";
    }
    // lib.genAttrs [
      "LANG"
      "LANGUAGE"
      "LC_ALL"
      "LC_CTYPE"
      "LC_MESSAGES"
      "LC_COLLATE"
      "LC_MONETARY"
      "LC_NUMERIC"
      "LC_TIME"
      "TZ"
      "TZDIR"
      "QT_QPA_PLATFORMTHEME"
      "QT_STYLE_OVERRIDE"
      "QT_PLUGIN_PATH"
      "QT_IM_MODULE"
      "QT_WAYLAND_DISABLE_WINDOWDECORATION"
      "GTK_IM_MODULE"
      "XMODIFIERS"
      "XCURSOR_THEME"
      "XCURSOR_SIZE"
      "NO_AT_BRIDGE"
    ] (name: sloth.envOr name "");

    # FHS 環境會在 /tmp/.X11-unix 掛 tmpfs,/tmp 必須存在。
    tmpfs = [ "/tmp" ];

    bind.rw = [
      # libpulse 連線前會在這個目錄 mkdir 與 chmod。
      (runtime "/pulse")
      # 從檔案選擇器挑的檔案經 document portal 出現在這裡。
      (runtime "/doc")
      (sloth.concat' sloth.xdgCacheHome "/fontconfig")
      (sloth.concat' sloth.xdgCacheHome "/mesa_shader_cache")
    ];

    # 只掛這兩個 socket,不掛整個 $XDG_RUNTIME_DIR:裡面還有 niri 的控制
    # socket(可執行任意程式)、ssh-agent 與 GPG agent。PulseAudio 不用內建的
    # sockets.pulse:它以唯讀掛載目錄,libpulse 會因無法 chmod 而失敗。
    sockets = {
      wayland = true;
      pipewire = true;
    };

    bind.ro = [
      "/etc/fonts"
      "/etc/localtime"
      "/etc/zoneinfo"
      (sloth.concat' sloth.xdgConfigHome "/fontconfig")
      (sloth.concat' sloth.xdgConfigHome "/gtk-3.0")
      (sloth.concat' sloth.xdgConfigHome "/gtk-4.0")
    ];

    bind.dev = [ "/dev/shm" ];
  };
}
