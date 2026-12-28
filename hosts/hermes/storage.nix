{
  hardware' = {
    disko = {
      device = "/dev/disk/by-id/nvme-CT1000P3PSSD8_24364AD5D8E0";
      espSize = "1G";
      swapSize = "32769M";
      luks = {
        enable = true;
        # 不设 PIN，见 WA-032。
        tpm2.enable = true;
      };
    };

    zram.memoryMax = 16 * 1024 * 1024 * 1024;
  };
}
