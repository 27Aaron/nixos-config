{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware'.yubikey;
in
{
  options.hardware'.yubikey = {
    enable = lib.mkEnableOption "YubiKey tools and smart card access";
    gui.enable = lib.mkEnableOption "YubiKey desktop GUI and touch notifications";
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = cfg.gui.enable -> cfg.enable;
          message = "hardware'.yubikey.gui.enable requires hardware'.yubikey.enable.";
        }
      ];
    }

    (lib.mkIf cfg.enable {
      programs.yubikey-manager.enable = true;

      programs.yubikey-touch-detector.enable = cfg.gui.enable;

      environment.systemPackages = [
        # 提供 fido2-token。
        pkgs.libfido2
      ]
      ++ lib.optional cfg.gui.enable pkgs.yubioath-flutter;

      # OATH 憑證存於硬體金鑰,此處僅保留 App 設定。
      preservation'.user.directories = lib.mkIf cfg.gui.enable [
        {
          directory = ".local/share/com.yubico.yubioath";
          mode = "0700";
        }
      ];

      # 通用 U2F/FIDO 權限(YubiKey 規則由 yubikey-manager 提供)。
      services.udev.packages = [ pkgs.libfido2 ];

      # libfido2 udev 規則引用 GROUP="plugdev"(實際權限由 uaccess 授予);見 WA-011。
      users.groups.plugdev = { };
    })
  ];
}
