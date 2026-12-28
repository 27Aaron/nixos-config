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

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      services.power-profiles-daemon.enable = true;
    })

    # 上游模块也可能启用，按最终状态判断。
    (lib.mkIf config.services.power-profiles-daemon.enable {
      preservation'.os.directories = [
        {
          directory = "/var/lib/power-profiles-daemon";
          mode = "0755";
        }
      ];
    })
  ];
}
