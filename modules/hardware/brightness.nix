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
    environment.systemPackages = [
      pkgs.brightnessctl
      pkgs.ddcutil
    ];

    # 外接螢幕經 DDC/CI 控制(須於 Noctalia 開啟 enable_ddcutil),僅載入 i2c-dev 並以 uaccess
    # 限定顯示控制器(PCI class 0x03*)的 I2C 匯流排;背光改用專用 backlight 群組,避免加入 i2c 與
    # video 群組而永久暴露所有 I2C 裝置與攝影機。
    boot.kernelModules = [ "i2c-dev" ];

    users.groups.backlight = { };
    user'.extraGroups = [ "backlight" ];

    services.udev.extraRules = ''
      ACTION=="add|change", SUBSYSTEM=="backlight", RUN+="${pkgs.coreutils}/bin/chgrp backlight /sys/class/backlight/%k/brightness", RUN+="${pkgs.coreutils}/bin/chmod g+w /sys/class/backlight/%k/brightness"
      SUBSYSTEM=="i2c-dev", KERNEL=="i2c-[0-9]*", ATTRS{class}=="0x03*", TAG+="uaccess"
    '';
  };
}
