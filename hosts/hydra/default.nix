{
  imports = [
    ./network.nix
  ];

  hardware'.kvm-guest.enable = true;
  profiles'.server.enable = true;

  development'.claude-code.enable = true;

  services' = {
    magpie = {
      enable = true;
      publicUrl = "http://10.10.10.254";
      web = {
        enable = true;
        bind = "10.10.10.254";
        lanInterface = "eth0";
        redirectPort = 80;
      };
    };

    mihomo-lite = {
      enable = true;
      allowLan = true;
      lanInterface = "eth0";
    };
  };

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "26.11";
}
