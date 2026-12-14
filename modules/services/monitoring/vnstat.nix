{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.vnstat;
in
{
  options.services'.vnstat = {
    enable = lib.mkEnableOption "vnStat network traffic monitor";
  };

  config = lib.mkIf cfg.enable {
    services.vnstat.enable = true;

    # 流量歷史對所有本機使用者可讀;persistence 預設 0755,故改由此處收緊。
    systemd.services.vnstat.serviceConfig.StateDirectoryMode = "0700";

    preservation'.os.directories = [
      {
        directory = "/var/lib/vnstat";
        user = "vnstatd";
        group = "vnstatd";
        mode = "0700";
      }
    ];
  };
}
