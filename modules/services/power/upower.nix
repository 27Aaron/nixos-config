{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.upower;
in
{
  options.services'.upower = {
    enable = lib.mkEnableOption "UPower power management daemon";
  };

  config = {
    services.upower.enable = lib.mkIf cfg.enable true;

    # 依最終服務狀態判斷,上游模組亦可能啟用。
    preservation'.os.directories = lib.mkIf config.services.upower.enable [
      "/var/lib/upower"
    ];
  };
}
