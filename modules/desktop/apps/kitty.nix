{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.kitty;
  fonts = config.desktop'.fonts;
  theme = config.desktop'.theme;
in
{
  options.desktop'.kitty.enable = lib.mkEnableOption "the kitty terminal";

  config = lib.mkIf cfg.enable {
    hm'.programs.kitty = {
      enable = true;

      # Kitty 沒有亮暗跟隨機制;Noctalia 目前只啟用 GTK template,故固定深色。
      themeFile = if theme.enable then "Catppuccin-${theme.flavorTitle}" else "Catppuccin-Macchiato";

      # 字型由 desktop'.fonts 安裝,這裡只指定家族名。
      font = lib.mkIf fonts.enable {
        name = fonts.mono;
        inherit (fonts) size;
      };

      settings = {
        hide_window_decorations = "titlebar-only";
        window_padding_width = "15";

        background_opacity = "0.85";
        background_blur = "30";

        remember_window_size = "yes";
        enable_audio_bell = false;

        tab_bar_edge = "top";
        tab_bar_style = "powerline";
        tab_powerline_style = "slanted";
        cursor_blink_interval = "0";
        mouse_hide_wait = "1";
      };
    };
  };
}
