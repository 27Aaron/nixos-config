{
  hardware'.kvm-guest = {
    enable = true;
    disk.enable = true;
    zramMemoryMax = 513 * 1024 * 1024;
  };
}
