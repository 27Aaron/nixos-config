{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.development'.cli;

  # 客戶端主機別名,來自 nix-secrets。檔案會複製進所有本機帳號都能讀取的
  # /nix/store,只能放別名,不可放金鑰或密碼。
  sshConfig = inputs.secrets + "/ssh/config";
in
{
  options.development'.cli.enable = lib.mkEnableOption "workstation CLI tools, GitHub CLI, lazygit, and personal SSH aliases";

  config = lib.mkIf cfg.enable {
    hm'.programs.lazygit.enable = true;

    hm'.home.packages = [
      pkgs.dmidecode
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

    # OpenSSH 10 要求 ~/.ssh/config 屬於本人,store 連結屬於 root;見 WA-006。
    hm'.home.activation.installSshConfig = lib.mkIf (builtins.pathExists sshConfig) (
      inputs.home-manager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        install -d -m 700 "$HOME/.ssh"
        rm -f "$HOME/.ssh/config"
        install -m 600 "${sshConfig}" "$HOME/.ssh/config"
      ''
    );

    preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
      {
        directory = ".config/gh";
        mode = "0700";
      }
      {
        directory = ".gnupg";
        mode = "0700";
      }
      ".local/state/lazygit"

      # nh 從固定路徑讀取 flake,倉庫本身與 eval 快取只在工作站持久化。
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
