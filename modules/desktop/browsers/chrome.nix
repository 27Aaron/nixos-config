{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.chrome;

  enabledFeatures = lib.concatStringsSep "," [
    "WaylandWindowDecorations"
    "SecretPortalKeyProviderUseForEncryption"
    "WebRtcPipeWireCamera"
  ];

  chrome = pkgs.google-chrome.override {
    commandLineArgs = lib.concatStringsSep " " (
      [ "--enable-features=${enabledFeatures}" ]
      ++ lib.optionals config.desktop'.fcitx5.enable [
        "--enable-wayland-ime"
        "--wayland-text-input-version=3"
      ]
    );
  };
in
{
  options.desktop'.chrome.enable = lib.mkEnableOption "Google Chrome";

  config = lib.mkIf cfg.enable {
    core'.nix.allowedUnfree = [ "google-chrome" ];

    hm'.home.packages = [ chrome ];

    # Chrome 於目錄內原子替換寫檔,不可拆為單檔 bind mount。
    preservation'.user.directories = [
      {
        directory = ".config/google-chrome";
        mode = "0700";
      }

      # 快取移至持久卷避免佔用 tmpfs(可逾 500M)。
      {
        directory = ".cache/google-chrome";
        mode = "0700";
      }

      # 新舊 NSS 憑證庫路徑並存,兩者皆須保留。
      {
        directory = ".pki";
        mode = "0700";
      }
      {
        directory = ".local/share/pki";
        mode = "0700";
      }
    ];
  };
}
