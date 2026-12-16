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

    # 依最終服務狀態判斷,上游模組亦可能啟用。
    (lib.mkIf config.services.power-profiles-daemon.enable {
      preservation'.os.directories = [ "/var/lib/power-profiles-daemon" ];
    })
  ];
}
