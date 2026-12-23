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
    home-assistant.enable = true;
    networkmanager.enable = true;
  };

  system.stateVersion = "26.11";
}
