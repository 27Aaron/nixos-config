{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services'.smartd;
in
{
  options.services'.smartd = {
    enable = lib.mkEnableOption "SMART and NVMe health monitoring";
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.smartmontools ];

    services.smartd = {
      enable = true;
      extraOptions = [
        "--interval=21600"
        "--savestates=/var/lib/smartmontools/smartd."
      ];
      # 僅於桌面主機轉送桌面通知,避免伺服器引入桌面相依。
      notifications.systembus-notify.enable = lib.mkDefault (
        config.profiles'.desktop.enable || config.desktop'.noctalia.enable
      );
    };

    systemd.services.smartd.serviceConfig = {
      StateDirectory = "smartmontools";
      StateDirectoryMode = "0750";
    };

    preservation'.os.directories = [
      {
        directory = "/var/lib/smartmontools";
        mode = "0750";
      }
    ];
  };
}
