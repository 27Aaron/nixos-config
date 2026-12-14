{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware'.kvm-guest;
in
{
  options.hardware'.kvm-guest = {
    enable = lib.mkEnableOption "the shared KVM guest baseline";

    disk.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to apply the plain Btrfs /dev/sda + GRUB layout via
        hardware'.disko.
      '';
    };

    zramMemoryMax = lib.mkOption {
      type = lib.types.ints.positive;
      default = 2 * 1024 * 1024 * 1024 + 1024 * 1024;
      description = "zram swap cap in bytes (default: 2049 MiB).";
    };
  };

  config = lib.mkIf cfg.enable {
    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

    networking = {
      useDHCP = lib.mkDefault false;
      useNetworkd = lib.mkDefault true;
    };

    # networkd 以 mkDefault(1000)開啟 resolved;用 999 關閉且仍允許主機直接覆寫。
    services.resolved.enable = lib.mkOverride 999 false;

    boot = {
      kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
      kernelParams = [
        "audit=0"
        "net.ifnames=0"
      ];

      initrd = {
        # 預設壓縮等級加 -T0 即可;-19 只省數 MiB 卻大幅拖慢重建。
        compressor = "zstd";
        compressorArgs = [ "-T0" ];

        # 比照 nixpkgs 的 profiles/qemu-guest.nix 並移除 virtio_balloon(見下方 install 規則);
        # 不直接匯入因該設定會無條件套用至所有主機。
        availableKernelModules = [
          "virtio_net"
          "virtio_pci"
          "virtio_mmio"
          "virtio_blk"
          "virtio_scsi"
          "9p"
          "9pnet_virtio"
          "virtiofs"
        ];
        kernelModules = [
          "virtio_console"
          "virtio_rng"
          "virtio_gpu"
        ];
      };
    };

    hardware'.grub.enable = lib.mkDefault true;

    hardware'.disko = lib.mkIf cfg.disk.enable {
      enable = lib.mkDefault true;
      device = lib.mkDefault "/dev/sda";
      bios.enable = lib.mkDefault true;
      tmpfsSize = lib.mkDefault "512M";
    };

    services'.zram = {
      enable = lib.mkDefault true;
      memoryPercent = lib.mkDefault 500;
      memoryMax = lib.mkDefault cfg.zramMemoryMax;
    };

    # /run 為 tmpfs,收緊日誌上限避免佔滿 VM 記憶體與小磁碟。
    core'.logging = {
      journalMaxUse = lib.mkDefault "256M";
      journalRuntimeMaxUse = lib.mkDefault "16M";
    };

    hardware'.persistence.enable = lib.mkDefault true;

    # 停用 balloon 避免宿主機回收低記憶體 VM;僅 blacklist 無法擋住明確 modprobe,須加 install 規則。
    boot.blacklistedKernelModules = [ "virtio_balloon" ];
    boot.extraModprobeConfig = ''
      install virtio_balloon ${pkgs.coreutils}/bin/true
    '';

    # 供 Proxmox 正常關機與回報 IP。
    services.qemuGuest.enable = true;
  };
}
