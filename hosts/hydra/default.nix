{
  imports = [
    ./hardware.nix
    ./network.nix
  ];

  time.timeZone = "Asia/Tokyo";

  development'.claude-code.enable = true;

  # 20 GB 磁碟;store 的緊急回收門檻比桌機低。
  nix.settings = {
    min-free = "2G";
    max-free = "5G";
  };

  services' = {
    avahi.enable = true;
    switch-inhibitors.enable = true;

    magpie = {
      enable = true;
      publicUrl = "http://10.10.10.254";
      web = {
        enable = true;
        bind = "10.10.10.254";
        port = 80;
      };
    };

    openssh = {
      enable = true;
      rootLogin = true;
    };

    mihomo-lite = {
      enable = true;
      allowLan = true;
    };
    tailscale.enable = true;

    node-exporter.enable = true;
    vnstat.enable = true;
  };

  system.stateVersion = "26.11";
}
