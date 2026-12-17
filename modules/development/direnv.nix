{
  config,
  lib,
  ...
}:
let
  cfg = config.development'.direnv;
in
{
  options.development'.direnv.enable = lib.mkEnableOption "direnv with nix-direnv";

  config = lib.mkIf cfg.enable {
    hm'.programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
      config.global.hide_env_diff = true;
    };

    preservation'.user.directories = [
      {
        directory = ".local/share/direnv";
        mode = "0700";
      }
    ];
  };
}
