{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.fwupd;
in
{
  options.services'.fwupd.enable = lib.mkEnableOption "fwupd firmware update daemon";

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      services.fwupd.enable = true;
    })

    # 依最終服務狀態判斷,上游模組亦可能啟用。
    (lib.mkIf config.services.fwupd.enable {
      preservation'.os.directories = [ "/var/lib/fwupd" ];
    })
  ];
}
