{ config, lib, ... }:
let
  cfg = config.profiles'.desktop;
in
{
  options.profiles'.desktop.enable = lib.mkEnableOption "the base graphical desktop profile";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.profiles'.server.enable;
        message = "profiles'.desktop and profiles'.server are mutually exclusive host roles.";
      }
    ];

    desktop' = {
      umbriel.enable = lib.mkDefault true;
      noctalia.enable = lib.mkDefault true;
      noctalia-greeter.enable = lib.mkDefault true;

      fonts.enable = lib.mkDefault true;
      theme.enable = lib.mkDefault true;
      cursor.enable = lib.mkDefault true;

      luciole.enable = lib.mkDefault true;
      trash.enable = lib.mkDefault true;
      mime-apps.enable = lib.mkDefault true;
      user-dirs.enable = lib.mkDefault true;

      fcitx5.enable = lib.mkDefault true;

      gnome-keyring.enable = lib.mkDefault true;

      pipewire.enable = lib.mkDefault true;
      kitty.enable = lib.mkDefault true;
    };

    services' = {
      avahi.enable = lib.mkDefault true;
      networkmanager.enable = lib.mkDefault true;
      openssh.enable = lib.mkDefault true;
    };
  };
}
