{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.vnstat;
in
{
  options.services'.vnstat.enable = lib.mkEnableOption "vnStat network traffic monitor";

  config = lib.mkIf cfg.enable {
    services.vnstat.enable = true;

    # 上游 StateDirectory 默认 0755，启动时会覆盖持久化权限。
    systemd.services.vnstat.serviceConfig.StateDirectoryMode = "0700";

    preservation'.os.directories = [
      {
        directory = "/var/lib/vnstat";
        user = "vnstatd";
        group = "vnstatd";
      }
    ];
  };
}
