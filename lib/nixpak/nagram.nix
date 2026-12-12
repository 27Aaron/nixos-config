{ sloth, nagram, ... }:
{
  imports = [
    ./gui.nix
    ./network.nix
  ];

  app.package = nagram;
  app.binPath = "bin/Nagram";
  flatpak.appId = "xyz.nextalone.nagram.desktop";

  bubblewrap.bind.rw = [
    (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/NagramDesktop"))
    # Nagram 設定裡的下載位置要指向這裡;沙箱內的家目錄是 tmpfs,存到
    # 其他路徑的檔案會在關閉後消失。
    (sloth.mkdir (sloth.concat' sloth.xdgDownloadDir "/Telegram"))
  ];
}
