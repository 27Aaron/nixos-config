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

  gtkTheme = pkgs.catppuccin-gtk.override {
    variant = cfg.flavor;
    accents = [ cfg.accent ];
  };

  gtkThemeSpec = {
    package = gtkTheme;
    name = "catppuccin-${cfg.flavor}-${cfg.accent}-standard";
  };

  kvantumTheme = pkgs.catppuccin-kvantum.override {
    variant = cfg.flavor;
    inherit (cfg) accent;
  };
in
{
  options.desktop'.theme = {
    enable = lib.mkEnableOption "the GTK and Qt theme";

    flavor = lib.mkOption {
      type = lib.types.enum (lib.attrNames flavorTitles);
      default = "mocha";
      description = "Dark Catppuccin flavor shared across desktop modules.";
    };

    lightFlavor = lib.mkOption {
      type = lib.types.enum (lib.attrNames flavorTitles);
      default = "latte";
      description = "Light Catppuccin flavor for apps that switch with system appearance.";
    };

    accent = lib.mkOption {
      type = lib.types.enum [
        "rosewater"
        "flamingo"
        "pink"
        "mauve"
        "red"
        "maroon"
        "peach"
        "yellow"
        "green"
        "teal"
        "sky"
        "sapphire"
        "blue"
        "lavender"
      ];
      default = "mauve";
      description = "Catppuccin accent color.";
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

    hm'.qt = {
      enable = true;
      platformTheme.name = "gtk3";
      style.name = "kvantum";

      # 目錄名由打包腳本決定:themes/catppuccin-<風味>-<強調色>。
      kvantum = {
        enable = true;
        settings.General.theme = "catppuccin-${cfg.flavor}-${cfg.accent}";
      };
    };

    # Kvantum 只掃描設定目錄下的主題子目錄,因此直接連結主題目錄。
    hm'.xdg.configFile."Kvantum/catppuccin-${cfg.flavor}-${cfg.accent}".source =
      "${kvantumTheme}/share/Kvantum/catppuccin-${cfg.flavor}-${cfg.accent}";

    # 圖示用 Papirus-Dark(nixpkgs 沒有 Catppuccin 圖示)。GTK3 的深色偏好寫在
    # extraConfig;GTK4 不讀這個鍵,深淺色由 Noctalia 決定。
    hm'.gtk = {
      enable = true;

      theme = gtkThemeSpec;
      gtk4.theme = gtkThemeSpec;

      iconTheme = {
        package = pkgs.papirus-icon-theme;
        name = "Papirus-Dark";
      };

      font = {
        name = cfg.fonts.ui;
        inherit (cfg.fonts) size;
      };

      gtk3.extraConfig.gtk-application-prefer-dark-theme = true;
    };
  };
}
