{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.gnome-keyring;
in
{
  options.desktop'.gnome-keyring.enable = lib.mkEnableOption "GNOME Keyring Secret Service";

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      services.gnome.gnome-keyring.enable = true;
    })

    # 上游模組只為 login 開啟 PAM 解鎖;桌面登入管理器須同步啟用。
    (lib.mkIf (config.services.gnome.gnome-keyring.enable && config.services.greetd.enable) {
      security.pam.services.greetd.enableGnomeKeyring = true;
    })

    (lib.mkIf (config.services.gnome.gnome-keyring.enable && config.services.displayManager.sddm.enable)
      {
        security.pam.services.sddm.enableGnomeKeyring = true;
      }
    )

    # 依最終服務狀態判斷(上游桌面模組亦可能啟用)。
    (lib.mkIf config.services.gnome.gnome-keyring.enable {
      preservation'.user.directories = [
        {
          directory = ".local/share/keyrings";
          mode = "0700";
        }
      ];
    })
  ];
}
