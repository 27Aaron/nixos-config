{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.chrome;

  mkNixPak = inputs.nixpak.lib.nixpak {
    inherit (pkgs) lib;
    inherit pkgs;
  };

  # Chrome 還需要 portal Secret 加密 cookie 與 PipeWire 相機;NIXOS_OZONE_WL
  # 由沙箱環境提供,包裝腳本會加上 Wayland 旗標。
  enabledFeatures = lib.concatStringsSep "," [
    "WaylandWindowDecorations"
    "SecretPortalKeyProviderUseForEncryption"
    "WebRtcPipeWireCamera"
  ];

  chrome = pkgs.google-chrome.override {
    commandLineArgs = "--enable-features=${enabledFeatures}";
  };

  sandboxed = mkNixPak {
    config =
      { sloth, ... }:
      {
        imports = [
          ../../../lib/nixpak/gui.nix
          ../../../lib/nixpak/network.nix
          ../../../lib/nixpak/fido.nix
        ];

        app.package = chrome;
        app.binPath = "bin/google-chrome-stable";
        flatpak.appId = "com.google.Chrome";

        bubblewrap = {
          bind.rw = [
            (sloth.concat' sloth.homeDir "/.config/google-chrome")
            (sloth.concat' sloth.homeDir "/.cache/google-chrome")
            (sloth.concat' sloth.homeDir "/.pki")
            (sloth.concat' sloth.homeDir "/.local/share/pki")
            (sloth.concat' sloth.homeDir "/Downloads")
          ];

          # Chrome 的包裝腳本只在 NIXOS_OZONE_WL 設定時啟用 Wayland。
          env.NIXOS_OZONE_WL = "1";
        };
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
    hm'.home.packages = [ (if cfg.sandbox then sandboxed.config.env else pkgs.google-chrome) ];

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
