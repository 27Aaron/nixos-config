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

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      services.upower.enable = true;
    })

    # 依最終服務狀態判斷,上游模組亦可能啟用。
    (lib.mkIf config.services.upower.enable {
      preservation'.os.directories = [ "/var/lib/upower" ];
    })
  ];
}
