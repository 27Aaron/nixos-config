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
      # GRUB 編輯器刻意不鎖定:VM 控制台權限即邊界;見 WA-026。
      grub = {
        enable = true;
        # 以 mkDefault 設 devices,讓 disko 的 BIOS 分割區乾淨覆寫而不混入 nodev。
        devices = lib.mkDefault [ "nodev" ];
        efiSupport = true;
        efiInstallAsRemovable = true;
        configurationLimit = lib.mkDefault 5;
      };
    };
  };
}
