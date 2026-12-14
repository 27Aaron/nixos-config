{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware'.brightness;
in
{
  options.hardware'.brightness = {
    enable = lib.mkEnableOption "display brightness control";
  };

  config = lib.mkIf cfg.enable {
    # Noctalia 直接寫入 /sys/class/backlight,需 brightnessctl udev 規則授予 video 群組權限。
    services.udev.packages = [ pkgs.brightnessctl ];
    environment.systemPackages = [
      pkgs.brightnessctl
      pkgs.ddcutil
    ];

    user'.extraGroups = [
      "i2c"
      "video"
    ];

    # 外接螢幕經 DDC/CI 控制(須於 Noctalia 開啟 enable_ddcutil)。
    hardware.i2c.enable = true;
  };
}
