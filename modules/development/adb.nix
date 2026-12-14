{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.development'.adb;
in
{
  options.development'.adb.enable = lib.mkEnableOption "Android platform tools";

  config = lib.mkIf cfg.enable {
    hm'.home.packages = [ pkgs.android-tools ];

    # uaccess 僅授予本機 seat,SSH 連線須透過 adbusers 群組存取;介面類別比照 systemd 70-uaccess.rules(ADB、fastboot、DbC)。
    users.groups.adbusers = { };
    user'.extraGroups = [ "adbusers" ];
    services.udev.extraRules = ''
      SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ENV{ID_USB_INTERFACES}=="*:dc0201:*|*:ff4201:*|*:ff4203:*", MODE="0660", GROUP="adbusers"
    '';

    # 保留 ADB 主機金鑰,避免重開機後重新授權。
    preservation'.user.directories = [
      {
        directory = ".android";
        mode = "0700";
      }
    ];
  };
}
