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

  config = {
    hardware.bluetooth.enable = lib.mkIf cfg.enable true;

    # 依最終服務狀態判斷,上游模組亦可能啟用。
    preservation'.os.directories = lib.mkIf config.hardware.bluetooth.enable [
      {
        directory = "/var/lib/bluetooth";
        mode = "0700";
      }
    ];
  };
}
