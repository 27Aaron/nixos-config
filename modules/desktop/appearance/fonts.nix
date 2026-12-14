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

  fontPkgs = inputs.fonts.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  options.desktop'.fonts = {
    enable = lib.mkEnableOption "the system fonts and fontconfig defaults";

    extraPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "Additional font packages installed system-wide.";
    };
  };

  config = lib.mkIf cfg.enable {
    fonts = {
      enableDefaultPackages = false;

      packages = [
        pkgs.maple-mono.NF-unhinted
        pkgs.nerd-fonts.symbols-only

        fontPkgs.lxgw-wenkai-tc
        fontPkgs.lxgw-wenkai
        fontPkgs.obel-mono

        pkgs.noto-fonts
        pkgs.noto-fonts-color-emoji
      ]
      ++ cfg.extraPackages;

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

    # 系統字型快取在 store,保留使用者快取避免重開機重建。
    preservation'.user.directories = [
      ".cache/fontconfig"
    ];
  };
}
