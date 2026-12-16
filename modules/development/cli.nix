{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.development'.cli;

  # 取自 nix-secrets 的主機別名;會複製進全域可讀的 /nix/store,嚴禁含金鑰或密碼。
  sshConfig = inputs.secrets + "/ssh/config";
in
{
  options.development'.cli.enable = lib.mkEnableOption "workstation CLI tools, Git tooling, GitHub CLI, and personal SSH aliases";

  config = lib.mkIf cfg.enable {
    hm' = {
      programs = {
        lazygit.enable = true;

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

      home = {
        packages = [
          pkgs.dmidecode
          pkgs.dust
          pkgs.duf
          pkgs.fastfetch
          pkgs.gh
          pkgs.git-trim
          pkgs.iperf3
          pkgs.just
          pkgs.lm_sensors
          pkgs.nmap
          pkgs.sops
          pkgs.ssh-to-age
          pkgs.usbutils
        ];

        # OpenSSH 10 要求 ~/.ssh/config 由本人擁有,store 連結屬 root;見 WA-006。
        activation.installSshConfig = lib.mkIf (builtins.pathExists sshConfig) (
          inputs.home-manager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            if [ -z "''${DRY_RUN:-}" ]; then
              (
                ${pkgs.coreutils}/bin/install -d -m 700 "$HOME/.ssh"
                tmp=$(${pkgs.coreutils}/bin/mktemp "$HOME/.ssh/.config.XXXXXX")
                trap '${pkgs.coreutils}/bin/rm -f "$tmp"' EXIT
                ${pkgs.coreutils}/bin/install -m 600 "${sshConfig}" "$tmp"
                ${pkgs.coreutils}/bin/mv -f "$tmp" "$HOME/.ssh/config"
              )
            fi
          ''
        );
      };
    };

    preservation'.user.directories = [
      {
        directory = ".config/gh";
        mode = "0700";
      }
      {
        directory = ".gnupg";
        mode = "0700";
      }
      {
        directory = ".local/state/lazygit";
        mode = "0700";
      }

      # nh 從固定路徑讀取 flake,僅於工作站持久化倉庫與 eval 快取。
      {
        directory = "nixos-config";
        mode = "0700";
      }
      {
        directory = ".cache/nix";
        mode = "0700";
      }
    ];
  };
}
