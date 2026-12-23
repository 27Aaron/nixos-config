let
  btrfsOptions = [
    "compress=zstd"
    "discard=async"
    "noatime"
  ];
in
{
  # 2 GB 記憶體執行 Home Assistant 時保留 100% zram 上限(未使用時不佔實體記憶體)。
  hardware'.zram.memoryPercent = 100;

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
