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
    services.fail2ban = {
      enable = true;
      bantime = "1h";
      # 10 分鐘內失敗 5 次封禁(已關密碼登入,放寬以免誤封)。
      maxretry = 5;
      bantime-increment = {
        enable = true;
        maxtime = "1w";
        rndtime = "10m";
      };
      # 內建 sshd jail 的 port 預設解析為 22;本儲存庫的 sshd 改用 233,不覆寫只會封鎖 22。
      jails.sshd.settings = {
        enabled = true;
        port = lib.concatMapStringsSep "," toString config.services.openssh.ports;
      };
    };

    # 上游設為 0750,服務啟動時會重設目錄,須維持持久化宣告的 0700。
    systemd.services.fail2ban.serviceConfig.StateDirectoryMode = lib.mkForce "0700";

    # 保留封禁紀錄,使遞增封禁時間跨重開機延續。
    preservation'.os.directories = [
      {
        directory = "/var/lib/fail2ban";
        mode = "0700";
      }
    ];
  };
}
