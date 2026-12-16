{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.chrome;
  nixpak = import ../../../lib/nixpak { inherit inputs pkgs; };

  # Chrome 還需要 portal Secret 加密 cookie 與 PipeWire 相機;NIXOS_OZONE_WL
  # 由沙箱環境提供,包裝腳本會加上 Wayland 旗標。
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

  sandboxed = nixpak.mkGuiApp {
    fido = true;
    config =
      { sloth, ... }:
      {
        app.package = chrome;
        app.binPath = "bin/google-chrome-stable";
        flatpak.appId = "com.google.Chrome";

        bubblewrap.bind.rw = [
          (sloth.mkdir (sloth.concat' sloth.homeDir "/.config/google-chrome"))
          (sloth.mkdir (sloth.concat' sloth.homeDir "/.cache/google-chrome"))
          (sloth.mkdir (sloth.concat' sloth.homeDir "/.pki"))
          (sloth.mkdir (sloth.concat' sloth.homeDir "/.local/share/pki"))
          (sloth.mkdir (sloth.concat' sloth.homeDir "/Downloads"))
        ];
      };
  };
in
{
  options.desktop'.chrome = {
    enable = lib.mkEnableOption "Google Chrome";

    sandbox = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Run Google Chrome in the nixpak sandbox. 1Password must use its standalone browser extension; the desktop helper cannot run sandboxed.";
    };
  };

  config = lib.mkIf cfg.enable {
    desktop'.fido2.enable = lib.mkIf cfg.sandbox true;
    hm'.home.packages = [ (if cfg.sandbox then sandboxed else chrome) ];

    # 保留整個 profile:Chrome 混放使用者資料與可重建元件,且於目錄內原子替換寫檔。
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

      # 保留新舊路徑的 NSS 共用憑證庫(Chrome 系程式使用),以免匯入憑證遺失。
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
