{
  imports = [
    ./hardware.nix
    ./storage.nix
  ];

  services' = {
    avahi.enable = true;
    networkmanager.enable = true;
    openssh.enable = true;
  };

  environment.enableAllTerminfo = false;

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "24.11";
}
