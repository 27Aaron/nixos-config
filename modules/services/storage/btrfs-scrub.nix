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
    services.btrfs.autoScrub = {
      enable = true;
      # 每月 1 日 04:00,避開 btrbk 的 00:00/12:00 快照。
      interval = "*-*-01 04:00:00";
    };

    # 保留掃描紀錄,供重開機後執行 btrfs scrub status 查詢。
    preservation'.os.directories = [
      "/var/lib/btrfs"
    ];
  };
}
