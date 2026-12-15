{
  imports = [
    ./hardware.nix
    ./keyboard.nix
    ./keyboard-backlight.nix
    ./power.nix
    ./storage.nix
  ];

  profiles' = {
    desktop.enable = true;
    workstation.enable = true;
    gaming.enable = true;
  };

  hardware'.yubikey = {
    enable = true;
    gui.enable = true;
  };

  desktop' = {
    claude-desktop.enable = true;
    dsh-desktop.enable = true;
    magpie.enable = true;
    telegram.enable = true;
    # 2880x1800 面板上預設字級太小。
    mangohud.fontSize = 28;
    power-profiles-daemon.enable = true;
    upower.enable = true;
  };

  services'.podman.enable = true;

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "24.11";
}
