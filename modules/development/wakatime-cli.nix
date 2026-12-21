{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.development'.wakatime-cli;
  wakatimeHome = "${config.user'.home}/.wakatime";
in
{
  options.development'.wakatime-cli.enable = lib.mkEnableOption "WakaTime CLI";

  config = lib.mkIf cfg.enable {
    hm' = {
      home = {
        packages = [ pkgs.wakatime-cli ];

        # 預設設定檔為 ~/.wakatime.cfg、資料置於 ~/.wakatime/,集中於單一目錄以便持久化。
        sessionVariables.WAKATIME_HOME = wakatimeHome;
      };

      # systemd --user 不載入 shell profile,同步寫入 environment.d 供編輯器與使用者服務使用。
      systemd.user.sessionVariables.WAKATIME_HOME = wakatimeHome;
    };

    preservation'.user.directories = [
      {
        directory = ".wakatime";
        mode = "0700";
      }
    ];
  };
}
