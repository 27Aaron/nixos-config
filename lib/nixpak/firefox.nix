{ sloth, firefox, ... }:
{
  imports = [
    ./gui.nix
    ./network.nix
  ];

  app.package = firefox;
  app.binPath = "bin/firefox";
  flatpak.appId = "org.mozilla.firefox";
  # nixpkgs 的 desktop file 叫 firefox.desktop;nixpak 會改名成 appId。
  flatpak.desktopFile = "firefox.desktop";

  bubblewrap.bind.rw = [
    (sloth.mkdir (sloth.concat' sloth.xdgConfigHome "/mozilla"))
    (sloth.mkdir (sloth.concat' sloth.xdgCacheHome "/mozilla"))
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
