{
  config,
  lib,
  ...
}:
let
  cfg = config.hardware'.grub;
in
{
  options.hardware'.grub = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to install GRUB as a removable EFI bootloader for firmware
        that drops systemd-boot NVRAM entries.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.boot.loader.systemd-boot.enable;
        message = "hardware'.grub replaces systemd-boot; disable hardware'.systemd-boot.";
      }
      {
        assertion = !config.boot.lanzaboote.enable;
        message = "hardware'.grub and hardware'.lanzaboote are exclusive bootloaders.";
      }
    ];

    # GRUB 編輯器刻意不鎖定:VM 控制台權限即邊界;見 WA-026。
    # 裝於 ESP 預設路徑,遺失 NVRAM 啟動項時仍可開機。
    boot.loader = {
      timeout = lib.mkDefault 2;
      grub = {
        enable = true;
        # 使用複數 devices 並以 mkDefault 設值,讓 disko 在 BIOS 分割區寫入的 devices 乾淨覆寫而不混入 nodev。
        devices = lib.mkDefault [ "nodev" ];
        efiSupport = true;
        efiInstallAsRemovable = true;
        configurationLimit = lib.mkDefault 5;
      };
    };
  };
}
