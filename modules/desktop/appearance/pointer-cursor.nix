{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.pointer-cursor;
  cursor = {
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Ice";
    size = 24;
  };
in
{
  options.desktop'.pointer-cursor.enable = lib.mkEnableOption "the pointer cursor theme";

  config = lib.mkIf cfg.enable {
    hm'.home.pointerCursor = {
      enable = true;
      inherit (cursor) package name size;
      gtk.enable = true;
    };

    # pointerCursor 已安裝游標套件;GTK cursorTheme 沿用名稱與大小但不再重複加入套件。
    hm'.gtk.cursorTheme = {
      inherit (cursor) name size;
      package = null;
    };
  };
}
