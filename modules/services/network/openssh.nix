{
  config,
  lib,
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
        PermitRootLogin = lib.mkDefault (if cfg.rootLogin then "prohibit-password" else "no");
        PasswordAuthentication = lib.mkDefault false;
        KbdInteractiveAuthentication = lib.mkDefault false;
      };
    };

    environment.enableAllTerminfo = lib.mkDefault true;

    # 持久化整個 /etc/ssh 會遮蔽 NixOS 生成的 sshd_config 與 authorized_keys.d。
    preservation'.os.files = [
      {
        file = "/etc/ssh/ssh_host_ed25519_key";
        how = "symlink";
        mode = "0600";
        configureParent = true;
      }
    ];
  };
}
