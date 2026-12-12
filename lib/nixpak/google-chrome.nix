{ sloth, google-chrome, ... }:
{
  imports = [
    ./gui.nix
    ./network.nix
  ];

  app.package = google-chrome;
  app.binPath = "bin/google-chrome";
  flatpak.appId = "com.google.Chrome";
  # nixpkgs 的 desktop file 叫 google-chrome.desktop;nixpak 會改名成 appId。
  flatpak.desktopFile = "google-chrome.desktop";

  bubblewrap.bind.rw = [
    (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/google-chrome"))
    (sloth.mkdir (sloth.concat' sloth.xdgCacheHome "/google-chrome"))
    # Chrome 系的共用 NSS 憑證庫;新舊路徑都保留。
    (sloth.mkdir (sloth.concat' sloth.homeDir "/.pki"))
    (sloth.mkdir (sloth.concat' sloth.homeDir "/.local/share/pki"))
    sloth.xdgDownloadDir
  ];

  bubblewrap.bind.ro = [
    (sloth.concat' sloth.homeDir "/.config/mimeapps.list")
    (sloth.concat' sloth.homeDir "/.config/user-dirs.dirs")
    # GPU 偵測;其餘 /sys 由 gui.nix 的 GPU 設定綁定。
    "/sys/bus/pci"
  ];

  # 尚未綁定 FIDO2 hidraw 與 1Password native messaging;兩者需要額外的
  # 裝置過濾與 host socket,留給後續變更。
}
