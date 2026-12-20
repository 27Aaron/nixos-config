{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.development'.cli;
in
{
  options.development'.cli.enable = lib.mkEnableOption "workstation CLI tools, Git tooling, and GitHub CLI";

  config = lib.mkIf cfg.enable {
    hm' = {
      programs = {
        delta = {
          enable = true;
          enableGitIntegration = true;
          options = {
            diff-so-fancy = true;
            line-numbers = true;
          };
        };

        git.lfs.enable = true;
      };

      home.packages = [
        pkgs.dmidecode
        pkgs.dust
        pkgs.duf
        pkgs.fastfetch
        pkgs.gh
        pkgs.git-trim
        pkgs.iperf3
        pkgs.lm_sensors
        pkgs.nixd
        pkgs.nixfmt-rs
        pkgs.nmap
        pkgs.sops
        pkgs.ssh-to-age
        pkgs.usbutils
      ];
    };

    preservation'.user.directories = [
      {
        directory = ".config/gh";
        mode = "0700";
      }
      {
        directory = ".cache/nix";
        mode = "0700";
      }
      {
        directory = "WorkSpace";
        mode = "0700";
      }
    ];
  };
}
