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
        # 只有遠端部署的主機才開放 root;其餘主機持有金鑰也只能以一般使用者
        # 登入,提權仍需 sudo 密碼。
        PermitRootLogin = lib.mkDefault (if cfg.rootLogin then "prohibit-password" else "no");
        PasswordAuthentication = lib.mkDefault false;
        KbdInteractiveAuthentication = lib.mkDefault false;
        PermitEmptyPasswords = lib.mkDefault false;
        # 純 Wayland 主機用不到 X11 轉發。
        X11Forwarding = lib.mkDefault false;
      };
    };

    environment.enableAllTerminfo = lib.mkDefault true;

    # 只持久化主機金鑰;保留整個 /etc/ssh 會遮住 NixOS 生成的 sshd_config
    # 與 authorized_keys.d(配方取自 preservation 的遷移指南)。
    preservation'.os.files = lib.mkIf config.hardware'.persistence.enable [
      {
        file = "/etc/ssh/ssh_host_ed25519_key";
        how = "symlink";
        configureParent = true;
      }
    ];
  };
}
