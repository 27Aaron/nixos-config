{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services'.smartd;
  hardening = import ../../../lib/systemd-hardening.nix { inherit lib; };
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

    systemd.services.smartd.serviceConfig = hardening.mkDefaults hardening.service // {
      StateDirectory = "smartmontools";
      StateDirectoryMode = "0750";
      # 讀取 NVMe/SATA SMART 需原始裝置節點、對應能力與 @raw-io;通知僅走本機 D-Bus 與 wall。
      PrivateDevices = false;
      PrivateNetwork = true;
      RestrictAddressFamilies = [ "AF_UNIX" ];
      CapabilityBoundingSet = [
        "CAP_SYS_RAWIO"
        "CAP_SYS_ADMIN"
        "CAP_DAC_OVERRIDE"
      ];
      SystemCallFilter = [
        "@system-service"
        "@raw-io"
        "~@clock @cpu-emulation @debug @module @mount @obsolete @privileged @reboot @resources @swap"
      ];
    };

    preservation'.os.directories = [
      {
        directory = "/var/lib/smartmontools";
        mode = "0750";
      }
    ];
  };
}
