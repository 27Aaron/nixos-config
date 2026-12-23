let
  btrfsOptions = [
    "compress=zstd"
    "discard=async"
    "noatime"
  ];
in
{
  # 2 GB 記憶體固定 1024 MiB 可用 zram(多預留 1 MiB 抵消 swap 標頭 4 KiB,並設 memoryPercent = 100 避免預設 50% 落在 ~942 MiB)。
  hardware'.zram = {
    memoryPercent = 100;
    memoryMax = 1025 * 1024 * 1024;
  };

  # /tmp 已由下方 R! glob 與 WA-027 管理,停用上游 cleanOnBoot 避免重複規則。
  boot.tmp.cleanOnBoot = false;

  # 以 R! 搭配 glob 於開機清空 /tmp,避免與 tmp.conf 的 q 規則衝突。
  systemd.tmpfiles.rules = [
    "R! /tmp/{*,.[!.]*,..?*} - - - - -"
  ];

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
