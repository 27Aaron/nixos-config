{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.plasma-login-manager;
in
{
  options.desktop'.plasma-login-manager = {
    enable = lib.mkEnableOption "the Plasma Login Manager";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      assertions = [
        {
          assertion =
            !config.services.displayManager.sddm.enable
            && !config.services.displayManager.noctalia-greeter.enable
            && !config.services.greetd.enable;
          message = "desktop'.plasma-login-manager cannot be combined with another display manager.";
        }
      ];

      services.displayManager.plasma-login-manager.enable = true;
    })

    (lib.mkIf config.services.displayManager.plasma-login-manager.enable {
      # 与上游 plasmalogin-tmpfiles.conf 一致（0750），避免 tmpfiles duplicate 告警并保留登录界面同步状态。
      preservation'.os.directories = [
        {
          directory = "/var/lib/plasmalogin";
          user = "plasmalogin";
          group = "plasmalogin";
          mode = "0750";
        }
      ];

      systemd.services.plasmalogin.unitConfig.RequiresMountsFor = [
        "/var/lib/plasmalogin"
      ];
    })
  ];
}
