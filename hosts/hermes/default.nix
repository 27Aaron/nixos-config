{
  imports = [
    ./hardware.nix
    ./storage.nix
  ];

  desktop'.umbriel.enable = true;

  services' = {
    avahi.enable = true;
    networkmanager.enable = true;
    openssh.enable = true;
  };

  environment.enableAllTerminfo = false;

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "24.11";
}
