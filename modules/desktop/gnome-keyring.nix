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

    # gnome-keyring.portal 標示 UseIn=gnome,Umbriel 桌面需明確指定 Secret 後端。
    (lib.mkIf (config.services.gnome.gnome-keyring.enable && config.programs.umbriel.enable) {
      xdg.portal.config.umbriel."org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
    })

    # 上游模組只為 login 開啟 PAM 解鎖;桌面以 greetd 登入,故同步啟用。
    (lib.mkIf (config.services.gnome.gnome-keyring.enable && config.services.greetd.enable) {
      security.pam.services.greetd.enableGnomeKeyring = true;
    })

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
