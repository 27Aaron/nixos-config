{
  imports = [
    ./hardware.nix
    ./power.nix
    ./storage.nix
  ];

  profiles' = {
    desktop.enable = true;
    development.enable = true;
  };

  desktop' = {
    # 瀏覽器沙箱不提供 1Password native messaging helper;擴充改用 standalone 模式。
    chrome.enable = true;
    firefox.enable = true;
    seahorse.enable = true;
    "1password".enable = true;
  };

  development' = {
    adb.enable = true;
    dsh.web = {
      enable = true;
      bind = "10.10.10.20";
      trustedHosts = [ "selene.local" ];
    };
  };

  services' = {
    fail2ban.enable = true;
    magpie.enable = true;
    openssh.rootLogin = true;
    vnstat.enable = true;
  };

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "23.05";
}
