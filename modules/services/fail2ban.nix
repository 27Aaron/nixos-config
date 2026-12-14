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
      jails.DEFAULT.settings.findtime = "10m";
    };

    # 保留封禁紀錄,使遞增封禁時間跨重開機延續。
    preservation'.os.directories = [
      {
        directory = "/var/lib/fail2ban";
        mode = "0700";
      }
    ];
  };
}
