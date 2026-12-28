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

    # networkd 用 mkDefault（1000）开启 resolved；999 关闭它且主机仍可直接覆盖。
    services.resolved.enable = lib.mkOverride 999 false;

    boot = {
      kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
      kernelParams = [
        "audit=0"
        "net.ifnames=0"
      ];

      # 无头虚拟机无音频和无线硬件，封锁驱动避免报无解码器或缺少 regulatory.db。
      blacklistedKernelModules = [
        "snd_hda_intel"
        "cfg80211"
      ];
      # systemd-networkd 探测 nl80211 会绕过 blacklist 直接 request_module。
      extraModprobeConfig = ''
        install cfg80211 ${lib.getExe' pkgs.coreutils "false"}
      '';

      initrd = {
        compressor = lib.mkDefault "zstd";
        compressorArgs = lib.mkDefault [ "-T0" ];

        # 复制自 profiles/qemu-guest.nix：NixOS 的 imports 无法按 cfg.enable 条件加载。
        availableKernelModules = [
          "virtio_net"
          "virtio_pci"
          "virtio_blk"
          "virtio_scsi"
        ];
        # virtio_balloon 用于向 Proxmox 上报内存占用。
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
        memoryMax = lib.mkDefault (513 * 1024 * 1024);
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
