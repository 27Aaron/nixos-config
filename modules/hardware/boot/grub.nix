{
  config,
  lib,
  ...
}:
let
  cfg = config.hardware'.grub;
in
{
  options.hardware'.grub.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = ''
      Whether to install GRUB as a removable EFI bootloader for firmware
      that drops systemd-boot NVRAM entries.
    '';
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.boot.loader.systemd-boot.enable;
        message = "hardware'.grub and hardware'.systemd-boot are exclusive bootloaders.";
      }
      {
        assertion = !config.boot.lanzaboote.enable;
        message = "hardware'.grub and hardware'.lanzaboote are exclusive bootloaders.";
      }
    ];

    boot.loader = {
      timeout = lib.mkDefault 2;
      # 刻意不锁定 GRUB 编辑器：虚拟机控制台权限即边界，见 WA-026。
      grub = {
        enable = true;
        # 用 mkDefault 设 devices，让 disko 的 BIOS 分区干净覆盖而不混入 nodev。
        devices = lib.mkDefault [ "nodev" ];
        efiSupport = true;
        efiInstallAsRemovable = true;
        # install-grub 写入新内核后才清理旧文件，256M ESP 保留 5 代不同内核会逼近容量上限。
        configurationLimit = lib.mkDefault 3;
      };
    };
  };
}
