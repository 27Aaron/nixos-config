{
  imports = [
    ./network.nix
  ];

  hardware'.kvm-guest.enable = true;
  profiles'.server.enable = true;

  services'.mihomo = {
    enable = true;
    allowLan = true;
    gateway = true;
    ipv6 = true;
    lanInterface = "eth0";
  };

  system.stateVersion = "26.05";
}
