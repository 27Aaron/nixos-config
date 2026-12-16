{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.power-profiles-daemon;
in
{
  options.services'.power-profiles-daemon = {
    enable = lib.mkEnableOption "power-profiles-daemon";
  };

  config = {
    services.power-profiles-daemon.enable = lib.mkIf cfg.enable true;

    # 依最終服務狀態判斷,上游模組亦可能啟用。
    preservation'.os.directories = lib.mkIf config.services.power-profiles-daemon.enable [
      "/var/lib/power-profiles-daemon"
    ];
  };
}
