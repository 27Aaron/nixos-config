{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.theme;
  fonts = config.desktop'.fonts;

  flavors = [
    "latte"
    "frappe"
    "macchiato"
    "mocha"
  ];
in
{
  options.desktop'.theme = {
    enable = lib.mkEnableOption "the desktop appearance defaults";

    # GTK/Qt 配色由 Noctalia palette 控制；此处 flavor 供 kitty 等静态配色程序使用。
    flavor = lib.mkOption {
      type = lib.types.enum flavors;
      default = "mocha";
      description = "Dark Catppuccin flavor for apps with static color schemes.";
    };

    lightFlavor = lib.mkOption {
      type = lib.types.enum flavors;
      default = "latte";
      description = "Light Catppuccin flavor for apps with static color schemes.";
    };

    flavorTitle = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = lib.toSentenceCase cfg.flavor;
      description = "Title-cased Catppuccin flavor name for apps expecting capitalized names.";
    };

    lightFlavorTitle = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = lib.toSentenceCase cfg.lightFlavor;
      description = "Title-cased light Catppuccin flavor name.";
    };
  };

  config = lib.mkIf (cfg.enable && !config.services.desktopManager.plasma6.enable) {
    desktop'.dconf.enable = lib.mkDefault true;

    # 让 Noctalia 的 GTK templates 找到 adw-gtk3 主题；Plasma 6 下交由 plasma-integration 与 kde-gtk-config 管理。
    environment.systemPackages = [ pkgs.adw-gtk3 ];

    hm'.qt = {
      enable = true;
      platformTheme.name = "gtk3";
    };

    # GTK 3/4 明暗主题由 Noctalia templates 管理，此处只设字体与图标。
    hm'.gtk = {
      enable = true;

      iconTheme = {
        package = pkgs.papirus-icon-theme;
        name = "Papirus-Dark";
      };
    }
    // lib.optionalAttrs fonts.enable {
      font = {
        name = fonts.ui;
        inherit (fonts) size;
      };
    };
  };
}
