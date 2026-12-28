{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.fail2ban;
in
{
  options.services'.fail2ban.enable = lib.mkEnableOption "fail2ban intrusion prevention";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.services.openssh.enable;
        message = "services'.fail2ban configures the sshd jail and requires services.openssh.enable.";
      }
    ];

    services.fail2ban = {
      enable = true;
      bantime = "1h";
      maxretry = 5;
      bantime-increment = {
        enable = true;
        maxtime = "1w";
        rndtime = "10m";
      };
      jails.sshd.settings = {
        # 默认 normal 模式（publickey=nofail）不计入失败公钥探测。
        filter = "sshd[mode=aggressive, publickey=any]";
      };
    };

    # 上游设 0750，启动时会覆盖持久化权限。
    systemd.services.fail2ban.serviceConfig.StateDirectoryMode = lib.mkForce "0700";

    preservation'.os.directories = [ "/var/lib/fail2ban" ];
  };
}
