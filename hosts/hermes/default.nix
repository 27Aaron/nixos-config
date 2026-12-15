{
  imports = [
    ./hardware.nix
    ./storage.nix
  ];

  desktop' = {
    umbriel.enable = true;
    noctalia.enable = true;
    noctalia-greeter.enable = true;

    fonts.enable = true;
    theme.enable = true;
    pointer-cursor.enable = true;
    pipewire.enable = true;
    kitty.enable = true;

    luciole.enable = true;
    user-dirs.enable = true;
    mime-apps.enable = true;
    trash.enable = true;

    fcitx5.enable = true;

    power-profiles-daemon.enable = true;
    upower.enable = true;
  };

  services' = {
    avahi.enable = true;
    networkmanager.enable = true;
    openssh.enable = true;
  };

  environment.enableAllTerminfo = false;

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "24.11";
}
