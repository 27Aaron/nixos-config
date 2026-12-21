{
  imports = [
    ./hardware.nix
    ./storage.nix
  ];

  development' = {
    antigravity-cli.enable = true;
    claude-code.enable = true;
    cli.enable = true;
    direnv.enable = true;
    lazygit.enable = true;
    rust = {
      enable = true;
      targetRamdisk = {
        enable = true;
        size = "32G";
      };
    };
    tmux.enable = true;
    wakatime-cli.enable = true;
  };

  hardware' = {
    disko.enable = true;
    lanzaboote.enable = true;
    persistence.enable = true;
    zram.enable = true;
  };

  profiles'.server.enable = true;

  services' = {
    code-server = {
      enable = true;
      bind = "::";
    };
    fwupd.enable = true;
    magpie = {
      enable = true;
      publicUrl = "http://selene.local:3430";
      web = {
        enable = true;
        bind = "::";
      };
    };
    networkmanager.enable = true;
  };

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "23.05";
}
