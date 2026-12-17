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

    # 以下 flavor 供 kitty、zed 等靜態配色程式使用。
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

    # 讓動態配色寫入 GTK 時能找到 adw-gtk3 主題。
    environment.systemPackages = [ pkgs.adw-gtk3 ];

    # iNiR 以 KDE platformTheme 並直接寫入 gtk-3.0/gtk-4.0 的 settings.ini 與 gtk.css,
    # 啟用時不透過 Home Manager 建立唯讀連結,避免配色與環境變數衝突。
    hm' = lib.mkIf (!config.programs.inir.enable) {
      qt = {
        enable = true;
        platformTheme.name = "gtk3";
      };

      gtk = {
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
  };
}
