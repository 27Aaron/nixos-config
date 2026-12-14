{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.theme;

  flavorTitles = {
    latte = "Latte";
    frappe = "Frappe";
    macchiato = "Macchiato";
    mocha = "Mocha";
  };
in
{
  options.desktop'.theme = {
    enable = lib.mkEnableOption "the desktop appearance defaults";

    # GTK/Qt 的顏色由 Noctalia 的 palette 決定;以下 flavor 供 Zed 與 kitty 使用。
    flavor = lib.mkOption {
      type = lib.types.enum (lib.attrNames flavorTitles);
      default = "mocha";
      description = "Dark Catppuccin flavor for Zed and kitty.";
    };

    lightFlavor = lib.mkOption {
      type = lib.types.enum (lib.attrNames flavorTitles);
      default = "latte";
      description = "Light Catppuccin flavor for Zed.";
    };

    flavorTitle = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = flavorTitles.${cfg.flavor};
      description = "Title-cased Catppuccin flavor name for apps expecting capitalized names.";
    };

    lightFlavorTitle = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = flavorTitles.${cfg.lightFlavor};
      description = "Title-cased light Catppuccin flavor name.";
    };

    fonts = {
      ui = lib.mkOption {
        type = lib.types.nonEmptyStr;
        default = "LXGW WenKai TC";
        description = "Primary UI, sans-serif, and serif font family.";
      };

      uiFallback = lib.mkOption {
        type = lib.types.nonEmptyStr;
        default = "LXGW WenKai";
        description = "Fallback UI font family for characters outside the primary variant.";
      };

      mono = lib.mkOption {
        type = lib.types.nonEmptyStr;
        default = "Maple Mono NF";
        description = "Monospace font family for terminals and editors.";
      };

      emoji = lib.mkOption {
        type = lib.types.nonEmptyStr;
        default = "Noto Color Emoji";
        description = "Color emoji font family.";
      };

      size = lib.mkOption {
        type = lib.types.ints.positive;
        default = 12;
        description = "Default UI and terminal font size in points.";
      };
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

      font = {
        name = cfg.fonts.ui;
        inherit (cfg.fonts) size;
      };
    };
  };
}
