{
  imports = [
    ./network.nix
  ];

  hardware'.kvm-guest.enable = true;
  profiles'.server.enable = true;

  services' = {
    adguardhome.enable = true;
    mosdns.enable = true;
  };

  system.stateVersion = "26.11";
}
