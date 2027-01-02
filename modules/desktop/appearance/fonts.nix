{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.fonts;
in
{
  options.desktop'.fonts = {
    enable = lib.mkEnableOption "the system fonts and fontconfig defaults";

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

    extraPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "Extra font packages installed system-wide.";
    };
  };

  config = lib.mkIf cfg.enable {
    fonts = {
      enableDefaultPackages = false;

      packages = [
        pkgs.maple-mono.NF-unhinted
        pkgs.nerd-fonts.symbols-only

        pkgs.lxgw-wenkai-tc
        pkgs.lxgw-wenkai

        pkgs.noto-fonts
        pkgs.noto-fonts-color-emoji
      ]
      ++ cfg.extraPackages;

      # mkBefore 确保声明字体排在上游桌面模块（如 Plasma 6 的 Noto/Hack）之前。
      fontconfig.defaultFonts = {
        serif = lib.mkBefore [
          cfg.ui
          cfg.uiFallback
        ];
        sansSerif = lib.mkBefore [
          cfg.ui
          cfg.uiFallback
        ];
        monospace = lib.mkBefore [
          cfg.mono
          cfg.ui
          cfg.uiFallback
        ];
        emoji = lib.mkBefore [ cfg.emoji ];
      };
    };

    # 系统字体缓存在 store，保留用户缓存避免重启后重建。
    preservation'.user.directories = [
      {
        directory = ".cache/fontconfig";
        mode = "0755";
      }
    ];
  };
}
