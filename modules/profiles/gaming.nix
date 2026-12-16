{ config, lib, ... }:
let
  cfg = config.profiles'.gaming;
in
{
  options.profiles'.gaming.enable = lib.mkEnableOption "the Steam gaming profile";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.profiles'.server.enable;
        message = "profiles'.gaming cannot be combined with profiles'.server.";
      }
    ];

    desktop' = {
      steam.enable = lib.mkDefault true;
      gamemode.enable = lib.mkDefault true;
      mangohud.enable = lib.mkDefault true;
    };
  };
}
