{
  imports = [
    ./hardware.nix
    ./network.nix
  ];

  # 20 GB 磁碟;store 的緊急回收門檻比桌機低。
  nix.settings = {
    min-free = "2G";
    max-free = "5G";
  };

  services' = {
    avahi.enable = true;
    switch-inhibitors.enable = true;
    mihomo = {
      enable = true;
      allowLan = true;
      gateway = true;
      ipv6 = true;
    };
    openssh = {
      enable = true;
      rootLogin = true;
    };
    vnstat.enable = true;
  };

  system.stateVersion = "26.05";
}
