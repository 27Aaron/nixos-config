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

    # 放磁碟以免大檔撐滿根 tmpfs。
    "@tmp" = {
      mountpoint = "/tmp";
      mountOptions = btrfsOptions ++ [
        "nosuid"
        "nodev"
      ];
    };
  }
  // lib.optionalAttrs (cfg.swapSize != null) {
    "@swap" = {
      mountpoint = "/swap";
      mountOptions = [
        "noatime"
        "nosuid"
        "nodev"
        "noexec"
      ];
      swap.swapfile.size = cfg.swapSize;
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
    inherit subvolumes;
  };

  # GPT partlabel 由屬性名生成(disk-main-<name>),改名會破壞 fstab 與 crypttab。
  dataPartitionName = if cfg.luks.enable then "luks" else "root";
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

    swapSize = lib.mkOption {
      type = lib.types.nullOr lib.types.nonEmptyStr;
      default = null;
      example = "32769M";
      description = "Btrfs swapfile size for hibernation; null disables it.";
    };

    luks = {
      enable = lib.mkEnableOption "LUKS encryption for the data partition";

      tpm2.enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Whether to enable TPM2 LUKS unlock in initrd. Bound to PCR 7;
          requires hardware'.lanzaboote.
        '';
      };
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

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = cfg.luks.enable -> cfg.enable;
          message = "hardware'.disko.luks.enable requires hardware'.disko.enable.";
        }
        {
          assertion = cfg.luks.tpm2.enable -> cfg.luks.enable;
          message = "hardware'.disko.luks.tpm2.enable requires hardware'.disko.luks.enable.";
        }
        {
          # 無 Secure Boot 時更換 initrd 不會改變 PCR 7,TPM 仍會釋放金鑰。
          assertion = cfg.luks.tpm2.enable -> config.hardware'.lanzaboote.enable;
          message = "hardware'.disko.luks.tpm2.enable requires Secure Boot through hardware'.lanzaboote.";
        }
      ];
    }

    (lib.mkIf cfg.enable {
      services.btrfs.autoScrub.enable = lib.mkDefault true;

      # 以 R! 搭配 glob 於開機清空 /tmp,避免與 tmp.conf 的 q 規則衝突。
      systemd.tmpfiles.rules = lib.optional (cfg.swapSize != null) "z /swap 0700 root root -" ++ [
        "R! /tmp/{*,.[!.]*,..?*} - - - - -"
      ];

      # amdgpu 休眠時將 VRAM 搬回主記憶體,預設 image_size(2/5 RAM)易觸發 ENOMEM。
      boot.kernel.sysfs.power.image_size = lib.mkIf (cfg.swapSize != null) 0;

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
                    mountOptions = [
                      "fmask=0177"
                      "dmask=0077"
                      "noexec"
                      "nosuid"
                      "nodev"
                    ];
                  };
                };

                ${dataPartitionName} = {
                  priority = 2;
                  size = "100%";
                  # 8309 = Linux LUKS; 8300 = Linux filesystem。
                  type = if cfg.luks.enable then "8309" else "8300";
                  content =
                    if cfg.luks.enable then
                      {
                        type = "luks";
                        name = "crypted";
                        settings = {
                          allowDiscards = true;
                          bypassWorkqueues = true;
                          crypttabExtraOpts = [
                            "same-cpu-crypt"
                            "submit-from-crypt-cpus"
                          ]
                          ++ lib.optionals cfg.luks.tpm2.enable [ "tpm2-device=auto" ];
                        };
                        content = btrfs;
                      }
                    else
                      btrfs;
                };
              };
          };
        };
      };
    })

    # 依最終服務狀態判斷,上游或主機亦可能獨立啟用。
    (lib.mkIf config.services.btrfs.autoScrub.enable {
      # 上游 StateDirectory 預設 0755 會在啟動時覆寫持久化權限。
      systemd.services."btrfs-scrub@".serviceConfig.StateDirectoryMode = "0700";

      preservation'.os.directories = [
        {
          directory = "/var/lib/btrfs";
          mode = "0700";
        }
      ];
    })
  ];
}
