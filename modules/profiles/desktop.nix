{ config, lib, ... }:
let
  cfg = config.profiles'.desktop;
in
{
  options.profiles'.desktop.enable = lib.mkEnableOption "the standard desktop profile";

  config = lib.mkIf cfg.enable {
    desktop' = {
      umbriel.enable = lib.mkDefault true;
      noctalia.enable = lib.mkDefault true;
      noctalia-greeter.enable = lib.mkDefault true;

      fonts.enable = lib.mkDefault true;
      theme.enable = lib.mkDefault true;
      pointer-cursor.enable = lib.mkDefault true;

      luciole.enable = lib.mkDefault true;
      trash.enable = lib.mkDefault true;
      mime-apps.enable = lib.mkDefault true;
      user-dirs.enable = lib.mkDefault true;

      # 瀏覽器沙箱不提供 1Password native messaging helper;擴充改用 standalone 模式。
      chrome.enable = lib.mkDefault true;
      firefox.enable = lib.mkDefault true;

      zed.enable = lib.mkDefault true;
      vscode.enable = lib.mkDefault true;

      fcitx5.enable = lib.mkDefault true;

      pipewire.enable = lib.mkDefault true;
      kitty.enable = lib.mkDefault true;
      seahorse.enable = lib.mkDefault true;
      # 1Password App 單獨使用;沙箱化瀏覽器的擴充走 standalone 模式。
      "1password".enable = lib.mkDefault true;
    };

    services' = {
      avahi.enable = lib.mkDefault true;
      networkmanager.enable = lib.mkDefault true;
      openssh.enable = lib.mkDefault true;
      vnstat.enable = lib.mkDefault true;
    };
  };
}
