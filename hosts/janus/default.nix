{
  imports = [
    ./hardware.nix
    ./network.nix
  ];

  profiles'.server.enable = true;

  services'.mihomo = {
    enable = true;
    allowLan = true;
    gateway = true;
    ipv6 = true;
  };

  system.stateVersion = "26.05";
}
