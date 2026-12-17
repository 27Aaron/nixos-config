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
        port = 3430;
        lanInterface = "eth0";
      };
    };

    mihomo-lite = {
      enable = true;
      allowLan = true;
      firewall = {
        lanInterface = "eth0";
        tcpPorts = [
          7890
          9090
        ];
      };
    };
  };

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "26.11";
}
