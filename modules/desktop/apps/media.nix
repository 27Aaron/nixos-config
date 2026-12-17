{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.media;
in
{
  options.desktop'.media.enable = lib.mkEnableOption "desktop image viewer and media player (Loupe and mpv)";

  config = lib.mkIf cfg.enable {
    hm' = {
      home.packages = [ pkgs.loupe ];

      programs.mpv = {
        enable = true;
        config = {
          hwdec = "auto-safe";
        };
      };
    };
  };
}
