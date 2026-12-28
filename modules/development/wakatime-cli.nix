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

        # 默认配置在 ~/.wakatime.cfg、数据在 ~/.wakatime/，集中到同一目录便于持久化。
        sessionVariables.WAKATIME_HOME = wakatimeHome;
      };

      # systemd --user 不加载 shell profile，同步写入 environment.d。
      systemd.user.sessionVariables.WAKATIME_HOME = wakatimeHome;
    };

    preservation'.user.directories = [ ".wakatime" ];
  };
}
