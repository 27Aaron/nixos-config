{ config, lib, ... }:
let
  cfg = config.profiles'.desktop;
in
{
  options.profiles'.desktop.enable = lib.mkEnableOption "the standard niri desktop profile (individual modules stay overridable)";

  # 全部使用 lib.mkDefault,主機可用一般賦值單獨關閉任一模組,不需 mkForce。
  config = lib.mkIf cfg.enable {
    desktop' = {
      greetd.enable = lib.mkDefault true;
      niri.enable = lib.mkDefault true;
      noctalia.enable = lib.mkDefault true;

      fonts.enable = lib.mkDefault true;
      theme.enable = lib.mkDefault true;
      pointer-cursor.enable = lib.mkDefault true;

      file-manager.enable = lib.mkDefault true;
      trash.enable = lib.mkDefault true;
      mime-apps.enable = lib.mkDefault true;
      user-dirs.enable = lib.mkDefault true;

      chrome.enable = lib.mkDefault true;
      firefox.enable = lib.mkDefault true;

      zed.enable = lib.mkDefault true;
      vscode.enable = lib.mkDefault true;

      fcitx5.enable = lib.mkDefault true;

      pipewire.enable = lib.mkDefault true;
      kitty.enable = lib.mkDefault true;
      seahorse.enable = lib.mkDefault true;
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
