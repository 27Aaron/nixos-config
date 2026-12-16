{
  config,
  lib,
  pkgs,
  sloth,
  ...
}:
let
  inherit (config.flatpak) appId;
  runtime = path: sloth.concat' sloth.runtimeDir path;
  appRuntime = runtime "/app/${appId}";
  mesaShaderCache = sloth.concat' sloth.xdgCacheHome "/nixpak/${appId}/mesa_shader_cache";
in
{
  # 僅暴露過濾後的 D-Bus 代理,隔離 systemd 使用者服務與鑰匙圈,避免沙箱內透過 systemd 在外部執行指令。
  dbus.policies = {
    ${appId} = "own";
    "${appId}.*" = "own";
    "org.freedesktop.DBus" = "talk";
    # dconf 服務僅用於寫入;不開放 ca.desrt.dconf,避免沙箱修改 host 設定。
    "org.freedesktop.Notifications" = "talk";
    "org.kde.StatusNotifierWatcher" = "talk";
    # 檔案選擇、開啟連結與深淺色偏好經由 portal;截圖與相機等敏感權限由 portal 確認。
    "org.freedesktop.portal.Desktop" = "talk";
    "org.freedesktop.portal.Documents" = "talk";
    "org.freedesktop.portal.Fcitx" = "talk";
    "org.freedesktop.portal.Fcitx.*" = "talk";
    "org.a11y.Bus" = "see";
  }
  # 系統匣以 StatusNotifierItem-<PID>-<n> 註冊,沙箱內 PID 較小。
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
    # D-Bus 位址都不進沙箱。不傳 TZ(空字串在 glibc 下會強制切到 UTC,改讀 /etc/localtime),
    # 亦不把 Wayland 原生輸入法刻意留空的 IM 變數強制設成空字串。
    clearEnv = true;
    env = {
      HOME = sloth.homeDir;
      USER = sloth.env "USER";
      XDG_RUNTIME_DIR = sloth.env "XDG_RUNTIME_DIR";
      XDG_CACHE_HOME = sloth.xdgCacheHome;
      XDG_CONFIG_HOME = sloth.xdgConfigHome;
      XDG_DATA_HOME = sloth.xdgDataHome;
      XDG_STATE_HOME = sloth.xdgStateHome;
      # 同一個程式的多次啟動共用此暫存目錄,讓 Chrome SingletonSocket 與 Telegram 單實例
      # IPC 能交接,同時仍與 host /tmp 及其他沙箱隔離。
      TMPDIR = appRuntime;
      XDG_SESSION_TYPE = "wayland";
      XDG_CURRENT_DESKTOP = sloth.envOr "XDG_CURRENT_DESKTOP" "umbriel";
      WAYLAND_DISPLAY = sloth.envOr "WAYLAND_DISPLAY" "wayland-0";
      TZDIR = sloth.envOr "TZDIR" "/etc/zoneinfo";
      LOCALE_ARCHIVE = "${pkgs.glibcLocales}/lib/locale/locale-archive";
      # 沙箱裡沒有 X11 socket,Qt 只能走 Wayland。
      QT_QPA_PLATFORM = "wayland";
      # Chromium 系包裝器靠這個變數加 Wayland 旗標;沙箱沒有 X11 socket。
      NIXOS_OZONE_WL = lib.mkDefault "1";
      # 檔案選擇器與開啟連結走 portal,不直接碰 host 的 xdg-open。
      GTK_USE_PORTAL = "1";
      NIXOS_XDG_OPEN_USE_PORTAL = "1";
      # gui.nix 綁定 host 的 /etc/fonts,沿用同一份 fontconfig。
      FONTCONFIG_FILE = "/etc/fonts/fonts.conf";
      # 每個沙箱使用獨立著色器快取,避免寫入 host 持久化快取或跨沙箱側信道。
      MESA_SHADER_CACHE_DIR = mesaShaderCache;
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
      "QT_QPA_PLATFORMTHEME"
      "QT_STYLE_OVERRIDE"
      "QT_PLUGIN_PATH"
      "QT_WAYLAND_DISABLE_WINDOWDECORATION"
      "XCURSOR_THEME"
      "XCURSOR_SIZE"
      "NO_AT_BRIDGE"
    ] (name: sloth.envOr name "");

    # FHS 環境會在 /tmp/.X11-unix 掛 tmpfs,/tmp 必須存在。
    # 不綁 host 的 /dev/shm:nixpak 晚於 tmpfs 執行 --dev /dev,會掛載新的私有
    # /dev tmpfs 並建立 /dev/shm,無須另列 tmpfs "/dev/shm"。
    tmpfs = [ "/tmp" ];

    bind.rw = [
      (sloth.mkdir appRuntime)
      # libpulse 連線前會在這個目錄 mkdir 與 chmod。
      (sloth.mkdir (runtime "/pulse"))
      # 只掛載本程式的 document portal 視圖,不暴露其他程式授權的檔案。
      [
        (runtime "/doc/by-app/${appId}")
        (runtime "/doc")
      ]
      (sloth.mkdir mesaShaderCache)
    ];

    # 僅掛載此二 socket,不掛整個 $XDG_RUNTIME_DIR(內含 Umbriel 控制 socket 與
    # SSH/GPG agent)。不用 sockets.pulse,因其唯讀掛載會導致 libpulse chmod 失敗。
    sockets = {
      wayland = true;
      pipewire = true;
    };

    bind.ro = [
      "/etc/fonts"
      "/etc/localtime"
      "/etc/zoneinfo"
      (sloth.concat' sloth.xdgCacheHome "/fontconfig")
      (sloth.concat' sloth.xdgConfigHome "/fontconfig")
      # 僅掛載 GTK 3 主題檔案,不掛整個目錄以免外洩 0700 的 bookmarks。
      (sloth.concat' sloth.xdgConfigHome "/gtk-3.0/settings.ini")
      (sloth.concat' sloth.xdgConfigHome "/gtk-3.0/gtk.css")
      (sloth.concat' sloth.xdgConfigHome "/gtk-3.0/noctalia.css")
      (sloth.concat' sloth.xdgConfigHome "/gtk-4.0")
    ];
  };
}
