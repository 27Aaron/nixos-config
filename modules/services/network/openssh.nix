{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services'.openssh;
in
{
  options.services'.openssh = {
    enable = lib.mkEnableOption "OpenSSH daemon";

    rootLogin = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to allow public-key root login, for hosts deployed remotely
        with `just deploy <target> root@<host>`.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    # 開放 root 登入的遠端部署目標預設啟用 fail2ban。
    services'.fail2ban.enable = lib.mkIf cfg.rootLogin (lib.mkDefault true);

    services.openssh = {
      enable = true;
      ports = lib.mkDefault [ 233 ];

      hostKeys = lib.mkDefault [
        {
          path = "/etc/ssh/ssh_host_ed25519_key";
          type = "ed25519";
        }
      ];

      settings = {
        # 僅遠端部署目標開放 root;其餘主機僅限一般使用者公鑰登入並以 sudo 提權。
        PermitRootLogin = lib.mkDefault (if cfg.rootLogin then "prohibit-password" else "no");
        PasswordAuthentication = lib.mkDefault false;
        KbdInteractiveAuthentication = lib.mkDefault false;
      };
    };

    environment.enableAllTerminfo = lib.mkDefault true;

    # 僅持久化主機金鑰;保留整個 /etc/ssh 會遮蔽 NixOS 生成的 sshd_config 與 authorized_keys.d。
    preservation'.os.files = [
      {
        file = "/etc/ssh/ssh_host_ed25519_key";
        how = "symlink";
        mode = "0600";
        configureParent = true;
      }
    ];

    # 公鑰位於 tmpfs,重開機即消失;由持久化私鑰重新推導供需要 .pub 的工具使用。
    systemd.services.sshd-pubkey = {
      description = "Derive the SSH host public key from the persisted private key";
      wantedBy = [ "sshd.service" ];
      before = [ "sshd.service" ];
      after = [ "sshd-keygen.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      path = [ pkgs.openssh ];
      script = ''
        set -eu
        if [ -s /etc/ssh/ssh_host_ed25519_key ] && [ ! -s /etc/ssh/ssh_host_ed25519_key.pub ]; then
          umask 022
          ssh-keygen -y -f /etc/ssh/ssh_host_ed25519_key > /etc/ssh/ssh_host_ed25519_key.pub
        fi
      '';
    };
  };
}
