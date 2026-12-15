{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.firefox;

  mkNixPak = inputs.nixpak.lib.nixpak {
    inherit (pkgs) lib;
    inherit pkgs;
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

        app.package = pkgs.firefox;
        app.binPath = "bin/firefox";
        flatpak.appId = "org.mozilla.firefox";

        bubblewrap = {
          bind.rw = [
            (sloth.concat' sloth.homeDir "/.config/mozilla")
            (sloth.concat' sloth.homeDir "/.cache/mozilla")
            (sloth.concat' sloth.homeDir "/Downloads")
          ];

          # Firefox 用 MOZ_ENABLE_WAYLAND(不是 Chromium 的 NIXOS_OZONE_WL)。
          env.MOZ_ENABLE_WAYLAND = "1";
        };
      };
  };
in
{
  options.desktop'.firefox = {
    enable = lib.mkEnableOption "Firefox";

    sandbox = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Run Firefox in the nixpak sandbox. 1Password must use its standalone browser extension; the desktop helper cannot run sandboxed.";
    };
  };

  config = lib.mkIf cfg.enable {
    desktop'.fido2.enable = lib.mkIf cfg.sandbox true;
    hm'.home.packages = [ (if cfg.sandbox then sandboxed.config.env else pkgs.firefox) ];

    # 保留整個 profile:storage/ 含互相關聯的網站登入資料庫,憑證(cert9.db/key4.db)亦在其中。
    preservation'.user.directories = [
      # Firefox 147 起新 profile 走 XDG_CONFIG_HOME;若 ~/.mozilla 存在會退回舊路徑,
      # 故不要建立或持久化它。
      {
        directory = ".config/mozilla";
        mode = "0700";
      }

      # 快取移至持久卷避免佔用 tmpfs(可逾 1G)。
      {
        directory = ".cache/mozilla";
        mode = "0700";
      }
    ];
  };
}
