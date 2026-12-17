{
  imports = [
    ./hardware.nix
    ./power.nix
    ./storage.nix
  ];

  services' = {
    avahi.enable = true;
    networkmanager.enable = true;
    openssh.enable = true;
  };

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "24.11";
}
