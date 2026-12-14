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
  # 僅暴露過濾後的 D-Bus 代理,隔離 systemd 使用者服務與鑰匙圈,避免沙箱內透過 systemd 在外部執行指令。
  dbus.policies = {
    ${appId} = "own";
    "${appId}.*" = "own";
    "org.freedesktop.DBus" = "talk";
    "ca.desrt.dconf" = "talk";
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

    # 僅掛載此二 socket,不掛整個 $XDG_RUNTIME_DIR(內含 niri 控制 socket 與
    # SSH/GPG agent)。不用 sockets.pulse,因其唯讀掛載會導致 libpulse chmod 失敗。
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
