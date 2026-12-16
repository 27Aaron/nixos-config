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
    (lib.mkIf (cfg.enable && config.programs.umbriel.enable) {
      xdg.portal.config.umbriel."org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
    })

    # 上游模組只為 login 開啟 PAM 解鎖;桌面以 greetd 登入,故同步啟用。
    (lib.mkIf (cfg.enable && config.services.greetd.enable) {
      security.pam.services.greetd.enableGnomeKeyring = true;
    })
  ];
}
