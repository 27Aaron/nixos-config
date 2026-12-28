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

    # 上游模块也可能启用，按最终状态判断。
    (lib.mkIf config.services.fwupd.enable {
      preservation'.os.directories = [
        {
          directory = "/var/lib/fwupd";
          mode = "0755";
        }
      ];
    })
  ];
}
