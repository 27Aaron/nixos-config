{
  config,
  lib,
  ...
}:
let
  cfg = config.development'.lazygit;
in
{
  options.development'.lazygit.enable = lib.mkEnableOption "lazygit terminal UI for Git";

  config = lib.mkIf cfg.enable {
    hm'.programs.lazygit.enable = true;

    preservation'.user.directories = [
      {
        directory = ".local/state/lazygit";
        mode = "0700";
      }
    ];
  };
}
