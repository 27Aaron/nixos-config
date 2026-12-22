{
  imports = [
    ./hardware.nix
    ./storage.nix
  ];

  hardware' = {
    bluetooth.enable = true;
    persistence.enable = true;
    zram.enable = true;
  };

  profiles'.server.enable = true;

  services' = {
    networkmanager.enable = true;
  };

  system.stateVersion = "26.11";
}
