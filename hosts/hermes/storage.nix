{
  hardware' = {
    disko = {
      enable = true;
      device = "/dev/disk/by-id/nvme-CT1000P3PSSD8_24364AD5D8E0";
      espSize = "1G";
      swapSize = "32769M";
      luks = {
        enable = true;
        # 不設 PIN,見 WA-032。
        tpm2.enable = true;
      };
    };

    persistence.enable = true;

    zram = {
      enable = true;
      memoryMax = 16 * 1024 * 1024 * 1024;
    };
  };
}
