{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.fail2ban;
in
{
  options.services'.fail2ban = {
    enable = lib.mkEnableOption "fail2ban intrusion prevention";
  };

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
        # 預設 normal 模式(publickey=nofail)不計入失敗公鑰探測。
        filter = "sshd[mode=aggressive, publickey=any]";
        # 預設 jail 僅封鎖 22 埠,須顯式對應 sshd 實際埠。
        port = lib.concatMapStringsSep "," toString config.services.openssh.ports;
      };
    };

    # 上游設 0750 會在啟動時覆寫持久化權限。
    systemd.services.fail2ban.serviceConfig.StateDirectoryMode = lib.mkForce "0700";

    preservation'.os.directories = [
      {
        directory = "/var/lib/fail2ban";
        mode = "0700";
      }
    ];
  };
}
