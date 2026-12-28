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

    # 上游模块只为 login 开启 PAM 解锁，桌面通过 greetd 登录需同步启用。
    (lib.mkIf (config.services.gnome.gnome-keyring.enable && config.services.greetd.enable) {
      security.pam.services.greetd.enableGnomeKeyring = true;
    })

    # 上游桌面模块也可能启用，按最终状态判断。
    (lib.mkIf config.services.gnome.gnome-keyring.enable {
      preservation'.user.directories = [ ".local/share/keyrings" ];
    })
  ];
}
