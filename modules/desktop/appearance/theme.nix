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

    # GTK/Qt 的顏色由 Noctalia 的 palette 決定;以下 flavor 供 kitty 等不支援動態配色之程式使用。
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

  config = lib.mkIf cfg.enable {
    desktop'.dconf.enable = lib.mkDefault true;

    # 讓 Noctalia 的 GTK templates 找到 adw-gtk3 主題。
    environment.systemPackages = [ pkgs.adw-gtk3 ];

    hm'.qt = {
      enable = true;
      platformTheme.name = "gtk3";
    };

    # GTK 3/4 的亮暗主題由 Noctalia templates 管理;這裡只設定字型與圖示。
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
