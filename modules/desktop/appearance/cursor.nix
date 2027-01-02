{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.cursor;
in
{
  options.desktop'.cursor = {
    enable = lib.mkEnableOption "the pointer cursor theme";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.bibata-cursors;
      description = "Cursor theme package.";
    };

    name = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "Bibata-Modern-Ice";
      description = "Cursor theme name within the package.";
    };

    size = lib.mkOption {
      type = lib.types.ints.positive;
      default = 24;
      description = "Default cursor size in pixels.";
    };
  };

  config = lib.mkIf cfg.enable {
    hm'.home.pointerCursor = {
      enable = true;
      inherit (cfg) package name size;
      # Plasma 6 下由 kde-gtk-config 同步 GTK 光标，避免重复接管。
      gtk.enable = !config.services.desktopManager.plasma6.enable;
    };
  };
}
