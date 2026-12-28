let
  btrfsOptions = [
    "compress=zstd"
    "discard=async"
    "noatime"
  ];
in
{
  # 2 GB 内存固定 1024 MiB 可用 zram（多留 1 MiB 抵消 swap 头部 4 KiB，memoryPercent = 100 避免默认 50% 落在约 942 MiB）。
  hardware'.zram = {
    memoryPercent = 100;
    memoryMax = 1025 * 1024 * 1024;
  };

  # /tmp 已由 persistence.nix 的 WA-027 规则清空，禁用上游 cleanOnBoot 避免重复规则。
  boot.tmp.cleanOnBoot = false;

  fileSystems = {
    "/" = {
      device = "none";
      fsType = "tmpfs";
      options = [
        "mode=755"
        "nodev"
        "nosuid"
        "size=512M"
      ];
    };

    "/boot" = {
      device = "/dev/disk/by-label/BOOT_EMMC";
      fsType = "vfat";
      options = [
        "fmask=0177"
        "dmask=0077"
        "noexec"
        "nosuid"
        "nodev"
      ];
    };

    "/nix" = {
      device = "/dev/disk/by-label/NIXOS_ROOT";
      fsType = "btrfs";
      options = [ "subvol=@nix" ] ++ btrfsOptions;
    };

    "/persistent" = {
      device = "/dev/disk/by-label/NIXOS_ROOT";
      fsType = "btrfs";
      options = [ "subvol=@persistent" ] ++ btrfsOptions;
      neededForBoot = true;
    };

    "/tmp" = {
      device = "/dev/disk/by-label/NIXOS_ROOT";
      fsType = "btrfs";
      options = [
        "subvol=@tmp"
      ]
      ++ btrfsOptions
      ++ [
        "nosuid"
        "nodev"
      ];
    };
  };
}
