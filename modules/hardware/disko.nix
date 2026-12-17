{
  config,
  inputs,
  lib,
  ...
}:
let
  cfg = config.hardware'.disko;

  btrfsOptions = [
    "compress=zstd"
    "discard=async"
    "noatime"
  ];

  subvolumes = {
    "@nix" = {
      mountpoint = "/nix";
      mountOptions = btrfsOptions;
    };

    "@persistent" = {
      mountpoint = "/persistent";
      mountOptions = btrfsOptions;
    };

    # /tmp 放磁碟以免大檔撐滿根 tmpfs,開機清空並由 tmp.conf 依齡清理。
    "@tmp" = {
      mountpoint = "/tmp";
      mountOptions = btrfsOptions ++ [
        "nosuid"
        "nodev"
      ];
    };
  };

  btrfs = {
    type = "btrfs";
    extraArgs = [
      "-f"
      "--csum"
      "xxhash64"
      "--label"
      "NixOS"
    ];
    mountpoint = "/btr_pool";
    mountOptions = [
      "noatime"
      "nosuid"
      "nodev"
      "subvolid=5"
    ];
    inherit subvolumes;
  };
in
{
  imports = [ inputs.disko.nixosModules.default ];

  options.hardware'.disko = {
    enable = lib.mkEnableOption "the disko-managed ephemeral NixOS layout";

    device = lib.mkOption {
      type = lib.types.nonEmptyStr;
      example = "/dev/disk/by-id/nvme-example";
      description = "Disk to format; prefer a stable /dev/disk/by-id/ path.";
    };

    tmpfsSize = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "4G";
      example = "4G";
      description = "Size of the ephemeral root tmpfs.";
    };

    espSize = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "256M";
      example = "1G";
      description = "Size of the EFI system partition.";
    };

    bios.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to create a 1 MiB BIOS boot partition (EF02). Disko then
        adds the disk to boot.loader.grub.devices, so GRUB installs the
        BIOS bootloader alongside the EFI one.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    # /btr_pool 收緊權限(僅 root 可遍歷),避免繞過各子卷掛載點限制。
    # ! 規則在 --clean 會被略過,故開機以 R! 清空 /tmp(含隱藏項目),定期清理由 tmp.conf 的 q 規則負責;
    # R! 僅於 --boot 執行,不影響 switch。
    systemd.tmpfiles.rules = [
      "z /btr_pool 0700 root root -"
      "R! /tmp/{*,.[!.]*,..?*} - - - - -"
    ];

    disko.devices = {
      nodev."/" = {
        fsType = "tmpfs";
        mountOptions = [
          "mode=755"
          "nodev"
          "nosuid"
          "size=${cfg.tmpfsSize}"
        ];
      };

      disk.main = {
        type = "disk";
        inherit (cfg) device;

        content = {
          type = "gpt";
          partitions =
            lib.optionalAttrs cfg.bios.enable {
              boot = {
                priority = 0;
                size = "1M";
                type = "EF02";
              };
            }
            // {
              esp = {
                priority = 1;
                size = cfg.espSize;
                type = "EF00";
                content = {
                  type = "filesystem";
                  format = "vfat";
                  mountpoint = "/boot";
                  extraArgs = [
                    "-n"
                    "BOOT"
                  ];
                  mountOptions = [ "umask=0077" ];
                };
              };

              # GPT partlabel 由屬性名生成(disk-main-root),改名會破壞 fstab。
              root = {
                priority = 2;
                size = "100%";
                # 8300 = Linux filesystem。
                type = "8300";
                content = btrfs;
              };
            };
        };
      };
    };
  };
}
