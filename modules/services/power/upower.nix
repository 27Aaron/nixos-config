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

    # 上游模块也可能启用，按最终状态判断。
    (lib.mkIf config.services.upower.enable {
      preservation'.os.directories = [
        {
          directory = "/var/lib/upower";
          mode = "0755";
        }
      ];
    })
  ];
}
