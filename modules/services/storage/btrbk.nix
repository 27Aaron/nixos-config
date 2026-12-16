{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.btrbk;
in
{
  options.services'.btrbk = {
    enable = lib.mkEnableOption "local Btrfs snapshots with btrbk";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = builtins.hasAttr "/btr_pool" config.fileSystems;
        message = "the btrbk source volume must be a configured filesystem mount";
      }
      {
        assertion = builtins.hasAttr "/snapshots" config.fileSystems;
        message = "the btrbk snapshot directory must be a configured filesystem mount; on disko hosts enable hardware'.disko.snapshots.enable.";
      }
    ];

    # 上游以 btrbk 帳號透過 sudo 呼叫 btrfs,故不可開啟 security.sudo.execWheelOnly。
    services.btrbk = {
      # 降低清理舊快照優先權,避免開機補跑拖慢系統。
      niceness = 15;
      ioSchedulingClass = "idle";

      instances.persistent = {
        onCalendar = "*-*-* 00,12:00:00";

        settings = {
          timestamp_format = "long-iso";
          snapshot_preserve_min = "24h";
          snapshot_preserve = "14d";

          volume."/btr_pool" = {
            snapshot_dir = "/snapshots";
            subvolume."@persistent".snapshot_create = "always";
          };
        };
      };
    };

    systemd.services.btrbk-persistent = {
      unitConfig.RequiresMountsFor = [
        "/btr_pool"
        "/snapshots"
      ];
      # 上游只設 StateDirectory 而未設權限,啟動時會重設回 0755;須維持持久化宣告的 0750。
      serviceConfig.StateDirectoryMode = "0750";
    };

    # btrbk 服務帳號家目錄兼 systemd StateDirectory。
    preservation'.os.directories = [
      {
        directory = "/var/lib/btrbk";
        user = "btrbk";
        group = "btrbk";
        mode = "0750";
      }
    ];
  };
}
