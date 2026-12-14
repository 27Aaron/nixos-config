{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.fonts;
  theme = config.desktop'.theme;

  fonts = inputs.fonts.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  options.desktop'.fonts = {
    enable = lib.mkEnableOption "the system fonts and fontconfig defaults";
  };

  config = lib.mkIf cfg.enable {
    fonts = {
      enableDefaultPackages = false;
      fontDir.enable = true;

      packages = [
        pkgs.maple-mono.NF-unhinted
        pkgs.nerd-fonts.symbols-only

        fonts.lxgw-wenkai-tc
        fonts.lxgw-wenkai

        pkgs.noto-fonts
        pkgs.noto-fonts-color-emoji
      ];

      fontconfig.defaultFonts = {
        serif = [
          theme.fonts.ui
          theme.fonts.uiFallback
        ];
        sansSerif = [
          theme.fonts.ui
          theme.fonts.uiFallback
        ];
        monospace = [ theme.fonts.mono ];
        emoji = [ theme.fonts.emoji ];
      };
    };

    # 系統字型快取在 store 裡,使用者快取仍會在第一次畫字時重建。
    preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
      ".cache/fontconfig"
    ];
  };
}
