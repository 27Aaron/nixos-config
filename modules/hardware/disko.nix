{
  config,
  inputs,
  lib,
  vars,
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
  }
  // lib.optionalAttrs cfg.snapshots.enable {
    "@snapshots" = {
      mountpoint = "/snapshots";
      mountOptions = btrfsOptions ++ [
        "nosuid"
        "nodev"
      ];
    };
  }
  # 遊戲庫獨立為 subvolume,避免被 @persistent 的快照涵蓋。
  // lib.optionalAttrs cfg.games.enable {
    "@games" = {
      mountpoint = "/games";
      mountOptions = btrfsOptions ++ [
        "nosuid"
        "nodev"
        "nofail"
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
    mountpoint = "/btr_pool";
    mountOptions = [
      "noatime"
      "nosuid"
      "nodev"
      "subvolid=5"
    ];
    inherit subvolumes;
  };
  # GPT partlabel 由屬性名生成(disk-main-<name>),改名會破壞 fstab 與 crypttab。
  dataPartitionName = if cfg.luks.enable then "luks" else "root";
  btrPoolAccess = if config.services'.btrbk.enable then "0750 root btrbk" else "0700 root root";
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
      description = "Btrfs swapfile size; null disables it.";
    };

    snapshots.enable = lib.mkEnableOption "a Btrfs subvolume at /snapshots for btrbk";

    games.enable = lib.mkEnableOption "a Btrfs subvolume at /games for game libraries, kept out of snapshots";

    luks = {
      enable = lib.mkEnableOption "LUKS encryption for the data partition";

      fido2.enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Whether to enable FIDO2 LUKS unlock in initrd. Enroll a key manually
          with systemd-cryptenroll.
        '';
      };

      tpm2.enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Whether to enable TPM2 LUKS unlock in initrd (tried before FIDO2 and
          passphrase). Bound to PCR 7; requires hardware'.lanzaboote.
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
          assertion = cfg.luks.fido2.enable -> cfg.luks.enable;
          message = "hardware'.disko.luks.fido2.enable requires hardware'.disko.luks.enable.";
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

      # disko 建立的 subvolume 屬於 root;tmpfiles 在 local-fs 之後調整擁有者,免去裝機後手動 chown。
      # /btr_pool 與 /snapshots 收緊權限(僅 root 或 btrbk 可遍歷),避免繞過各子卷掛載點限制。
      # ! 規則在 --clean 會被略過,故開機以 R! 清空 /tmp(含隱藏項目),定期清理由 tmp.conf 的 q 規則負責;
      # R! 僅於 --boot 執行,不影響 switch。
      systemd.tmpfiles.rules =
        lib.optional cfg.games.enable "d /games 0700 ${vars.username} users -"
        ++ lib.optional cfg.snapshots.enable "z /snapshots ${btrPoolAccess} -"
        ++ [
          "z /btr_pool ${btrPoolAccess} -"
          "R! /tmp/{*,.[!.]*,..?*} - - - - -"
        ];

      # 磁碟 swap 僅供休眠(執行期走 zram)。amdgpu 凍結時會將 VRAM 搬回系統記憶體,
      # 預設 image_size(2/5 RAM)易觸發 ENOMEM,設 0 改以盡量寫入 swap。
      boot.kernel.sysfs.power.image_size = lib.mkIf (cfg.swapSize != null) 0;

      # FIDO2 解鎖需 USB HID 驅動。登記對分割區操作(開機依序嘗試 TPM2、FIDO2、密碼):
      #   FIDO2: sudo systemd-cryptenroll --fido2-device=auto /dev/disk/by-partlabel/disk-main-luks
      #   TPM2:  sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/disk/by-partlabel/disk-main-luks
      # 無鍵盤主機 FIDO2 加 --fido2-with-client-pin=no;無 PIN 的 TPM2 見 WA-022、WA-023 與 SECURITY.md。
      boot.initrd.availableKernelModules = lib.optionals cfg.luks.fido2.enable [
        "usbhid"
        "hid_generic"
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
                          ++ lib.optionals cfg.luks.tpm2.enable [ "tpm2-device=auto" ]
                          ++ lib.optionals cfg.luks.fido2.enable [
                            "fido2-device=auto"
                            # 未插金鑰時 2 秒後改以密碼解鎖(預設 30 秒)。
                            "token-timeout=2"
                          ];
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
  ];
}
