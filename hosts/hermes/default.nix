{
  imports = [
    ./hardware.nix
    ./power.nix
    ./storage.nix
  ];

  desktop' = {
    fcitx5.enable = true;
    fonts.enable = true;
    pipewire.enable = true;
    plasma-login-manager.enable = true;
    plasma.enable = true;
    trash.enable = true;
    user-dirs.enable = true;
  };

  development' = {
    antigravity-cli.enable = true;
    claude-code.enable = true;
    cli.enable = true;
    direnv.enable = true;
    lazygit.enable = true;
    rust.enable = true;
    tmux.enable = true;
    wakatime-cli.enable = true;
  };

  hardware' = {
    bluetooth.enable = true;
    disko.enable = true;
    lanzaboote.enable = true;
    persistence.enable = true;
    zram.enable = true;
  };

  services' = {
    avahi.enable = true;
    fwupd.enable = true;
    networkmanager.enable = true;
    openssh.enable = true;
    power-profiles-daemon.enable = true;
    upower.enable = true;
  };

  time.timeZone = "Asia/Tokyo";
  system.stateVersion = "24.11";
}
