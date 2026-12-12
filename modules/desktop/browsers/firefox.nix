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
    specialArgs = {
      firefox = pkgs.firefox;
    };
    config = { ... }: {
      imports = [ ../../../lib/nixpak/firefox.nix ];
    };
  };
in
{
  options.desktop'.firefox.enable = lib.mkEnableOption "Firefox";

  config = lib.mkIf cfg.enable {
    desktop'.fido2.enable = true;
    hm'.home.packages = [ sandboxed.config.env ];

    # profile 整個保留:storage/ 存放網站登入狀態,各資料庫彼此關聯,不宜拆開。
    # 憑證位於 profile 內的 cert9.db/key4.db,無需另外登記。
    preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
      {
        directory = ".config/mozilla";
        mode = "0700";
      }

      # 快取放在持久卷以免佔用 tmpfs(可達 1G 以上)。
      {
        directory = ".cache/mozilla";
        mode = "0700";
      }
    ];
  };
}
