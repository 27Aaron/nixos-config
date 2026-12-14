{
  hardware'.kvm-guest = {
    enable = true;
    disk.enable = true;
    # 1 GB 記憶體下調 zram 上限(預設 2049 MiB 過大)。
    zramMemoryMax = 513 * 1024 * 1024;
  };
}
