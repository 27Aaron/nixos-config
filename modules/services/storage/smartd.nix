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
      autodetect = true;
      extraOptions = [
        "--interval=21600"
        "--savestates=/var/lib/smartmontools/smartd."
      ];
      # 桌面主機才轉送通知到桌面環境,伺服器不帶入桌面相依。
      notifications.systembus-notify.enable = lib.mkDefault config.profiles'.desktop.enable;
    };

    systemd.services.smartd.serviceConfig = {
      StateDirectory = "smartmontools";
      StateDirectoryMode = "0750";
    };

    preservation'.os.directories = lib.mkIf config.hardware'.persistence.enable [
      {
        directory = "/var/lib/smartmontools";
        mode = "0750";
      }
    ];
  };
}
