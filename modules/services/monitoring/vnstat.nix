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

    # 上游 StateDirectory 預設 0755 會在啟動時覆寫持久化權限。
    systemd.services.vnstat.serviceConfig.StateDirectoryMode = lib.mkForce "0700";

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
