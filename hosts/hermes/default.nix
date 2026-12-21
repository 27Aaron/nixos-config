{
  imports = [
    ./hardware.nix
    ./power.nix
    ./storage.nix
  ];

  desktop' = {
    "1password".enable = true;
    chrome.enable = true;
    cursor.enable = true;
    dconf.enable = true;
    fcitx5.enable = true;
    firefox.enable = true;
    fonts.enable = true;
    gnome-keyring.enable = true;
    kitty.enable = true;
    luciole.enable = true;
    magpie.enable = true;
    media.enable = true;
    mime-apps.enable = true;
    niri.enable = true;
    noctalia-greeter.enable = true;
    noctalia.enable = true;
    pipewire.enable = true;
    seahorse.enable = true;
    telegram.enable = true;
    theme.enable = true;
    trash.enable = true;
    user-dirs.enable = true;
    vscode.enable = true;
    zed.enable = true;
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
