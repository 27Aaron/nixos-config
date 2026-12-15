{
  hardware'.disko = {
    enable = true;
    device = "/dev/disk/by-id/nvme-CT1000P3PSSD8_24364AD5D8E0";
    espSize = "1G";
    swapSize = "32769M";
    snapshots.enable = true;
    # /games 不進 btrbk 快照;Steam 遊戲庫應設於此。
    games.enable = true;
    luks.enable = true;
    # 不設 PIN,見 WA-023。
    luks.tpm2.enable = true;
  };

  hardware'.persistence.enable = true;

  services' = {
    zram = {
      enable = true;
      memoryMax = 16 * 1024 * 1024 * 1024;
    };

    smartd.enable = true;
    btrfs-scrub.enable = true;
    btrbk.enable = true;
  };
}
