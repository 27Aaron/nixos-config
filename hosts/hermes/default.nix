{
  imports = [
    ./hardware.nix
    ./storage.nix
  ];

  profiles'.desktop.enable = true;

  services' = {
    power-profiles-daemon.enable = true;
    upower.enable = true;
  };

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "24.11";
}
