let
  btrfsOptions = [
    "compress=zstd"
    "discard=async"
    "noatime"
  ];
in
{
  hardware'.zram.memoryMax = 512 * 1024 * 1024;

  services.btrfs.autoScrub.enable = true;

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
