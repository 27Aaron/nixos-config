{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.btrfs-scrub;
in
{
  options.services'.btrfs-scrub = {
    enable = lib.mkEnableOption "monthly Btrfs data scrubbing";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = builtins.hasAttr "/btr_pool" config.fileSystems;
        message = "services'.btrfs-scrub scrubs /btr_pool, which must be a configured filesystem mount.";
      }
    ];

    services.btrfs.autoScrub = {
      enable = true;
      # 只掃描資料池;預設會納入當下所有 btrfs 掛載點(含臨時外接碟)。
      fileSystems = [ "/btr_pool" ];
      # 每月 1 日 04:00,避開 btrbk 的 00:00/12:00。
      interval = "*-*-01 04:00:00";
    };

    # 停機後兩個 Persistent timer 可能同時補跑;延後並排在 btrbk 之後,降低 I/O 競爭。
    systemd.services."btrfs-scrub@" = {
      after = lib.optionals config.services'.btrbk.enable [ "btrbk-persistent.service" ];
    };
    systemd.timers."btrfs-scrub@btr_pool" = {
      # 實例須以 drop-in 疊加在模板上,否則會覆蓋模板的 OnCalendar 與 Persistent。
      overrideStrategy = "asDropin";
      timerConfig = {
        AccuracySec = "1h";
        RandomizedDelaySec = "30min";
      };
    };

    # 保留掃描紀錄,供重開機後執行 btrfs scrub status 查詢。
    preservation'.os.directories = [
      "/var/lib/btrfs"
    ];
  };
}
