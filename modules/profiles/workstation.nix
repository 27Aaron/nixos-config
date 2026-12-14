{ config, lib, ... }:
let
  cfg = config.profiles'.workstation;
in
{
  options.profiles'.workstation.enable = lib.mkEnableOption "the interactive development workstation profile";

  config = lib.mkIf cfg.enable {
    development' = {
      cli.enable = lib.mkDefault true;
      zsh.enable = lib.mkDefault true;
      project-env.enable = lib.mkDefault true;
      toolchain.enable = lib.mkDefault true;
      claude-code.enable = lib.mkDefault true;
      dsh.enable = lib.mkDefault true;
    };
  };
}
