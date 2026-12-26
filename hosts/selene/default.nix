{ config, ... }:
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
    helix.enable = true;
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
    samba = {
      enable = true;
      shares.WorkSpace = {
        path = "${config.user'.home}/WorkSpace";
      };
    };
  };

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "23.05";
}
