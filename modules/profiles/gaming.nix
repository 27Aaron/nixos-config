{ config, lib, ... }:
let
  cfg = config.profiles'.gaming;
in
{
  options.profiles'.gaming.enable = lib.mkEnableOption "the Steam gaming profile";

  config = lib.mkIf cfg.enable {
    desktop' = {
      steam.enable = lib.mkDefault true;
      gamemode.enable = lib.mkDefault true;
      mangohud.enable = lib.mkDefault true;
    };
  };
}
