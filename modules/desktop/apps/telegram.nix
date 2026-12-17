{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.telegram;
in
{
  options.desktop'.telegram.enable = lib.mkEnableOption "the official Telegram Desktop client";

  config = lib.mkIf cfg.enable {
    hm'.home.packages = [ pkgs.telegram-desktop ];

    preservation'.user.directories = [
      {
        directory = ".local/share/TelegramDesktop";
        mode = "0700";
      }
    ];
  };
}
