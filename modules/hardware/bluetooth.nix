{
  config,
  lib,
  ...
}:
let
  cfg = config.hardware'.bluetooth;
in
{
  options.hardware'.bluetooth = {
    enable = lib.mkEnableOption "Bluetooth support";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      hardware.bluetooth.enable = true;
    })

    # 依最終服務狀態判斷,上游模組亦可能啟用。
    (lib.mkIf config.hardware.bluetooth.enable {
      preservation'.os.directories = [
        {
          directory = "/var/lib/bluetooth";
          mode = "0700";
        }
      ];
    })
  ];
}
