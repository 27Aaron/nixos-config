{
  imports = [
    ./hardware.nix
    ./power.nix
    ./storage.nix
  ];

  profiles' = {
    desktop.enable = true;
    workstation.enable = true;
  };

  development' = {
    adb.enable = true;
    dsh.web = {
      enable = true;
      bind = "10.10.10.20";
      trustedHosts = [ "selene.local" ];
    };
  };

  services' = {
    magpie.enable = true;
    openssh.rootLogin = true;
  };

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "23.05";
}
