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
  options.hardware'.kvm-guest.enable = lib.mkEnableOption "the shared KVM guest baseline";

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
        compressor = lib.mkDefault "zstd";
        compressorArgs = lib.mkDefault [ "-T0" ];

        # 複製自 profiles/qemu-guest.nix:NixOS 的 imports 無法依 cfg.enable 條件載入。
        availableKernelModules = [
          "virtio_net"
          "virtio_pci"
          "virtio_blk"
          "virtio_scsi"
        ];
        # virtio_balloon 供 Proxmox 回報記憶體用量。
        kernelModules = [
          "virtio_balloon"
          "virtio_console"
          "virtio_rng"
        ];
      };
    };

    hardware' = {
      grub.enable = lib.mkDefault true;

      disko = {
        enable = lib.mkDefault true;
        device = lib.mkDefault "/dev/sda";
        bios.enable = lib.mkDefault true;
        tmpfsSize = lib.mkDefault "512M";
      };

      persistence.enable = lib.mkDefault true;

      zram = {
        enable = lib.mkDefault true;
        memoryPercent = lib.mkDefault 500;
        memoryMax = lib.mkDefault (512 * 1024 * 1024);
      };
    };

    core'.logging = {
      journalMaxUse = lib.mkDefault "256M";
      journalRuntimeMaxUse = lib.mkDefault "16M";
      coredumpMaxUse = lib.mkDefault "128M";
    };

    services.qemuGuest.enable = lib.mkDefault true;
  };
}
