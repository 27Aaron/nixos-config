{ config, lib, ... }:
let
  cfg = config.profiles'.server;
in
{
  options.profiles'.server.enable = lib.mkEnableOption "the remotely deployed headless server profile";

  config = lib.mkIf cfg.enable {
    services' = {
      avahi.enable = lib.mkDefault true;
      fail2ban.enable = lib.mkDefault true;
      openssh = {
        enable = lib.mkDefault true;
        rootLogin = lib.mkDefault true;
      };
      vnstat.enable = lib.mkDefault true;
    };
  };
}
