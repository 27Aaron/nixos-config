{
  hardware' = {
    disko = {
      device = "/dev/disk/by-id/nvme-UncertainTruth_LX700_U25202KBD1090";
      espSize = "1G";
      luks = {
        enable = true;
        # 不設 PIN,見 WA-032。
        tpm2.enable = true;
      };
    };

    zram.memoryMax = 32 * 1024 * 1024 * 1024;
  };
}
