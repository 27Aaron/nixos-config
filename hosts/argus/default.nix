{
  imports = [
    ./network.nix
  ];

  hardware'.kvm-guest.enable = true;
  profiles'.server.enable = true;

  services' = {
    adguardhome = {
      enable = true;
      webPort = 80;
    };
    mosdns.enable = true;
  };

  system.stateVersion = "26.11";
}
