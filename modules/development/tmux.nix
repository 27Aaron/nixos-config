{
  config,
  lib,
  ...
}:
let
  cfg = config.development'.tmux;
in
{
  options.development'.tmux.enable = lib.mkEnableOption "tmux terminal multiplexer";

  config = lib.mkIf cfg.enable {
    hm'.programs.tmux.enable = true;
  };
}
