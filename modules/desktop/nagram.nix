{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.nagram;

  mkNixPak = inputs.nixpak.lib.nixpak {
    inherit (pkgs) lib;
    inherit pkgs;
  };

  nagram = inputs.nagram.packages.${pkgs.stdenv.hostPlatform.system}.nagram-desktop;

  # FHS 環境本身會掛入整個家目錄與 /run;外層包 nixpak 後僅可見放行路徑,其餘檔案經 portal 取用。
  sandboxed = mkNixPak {
    config =
      { sloth, ... }:
      {
        imports = [
          ../../lib/nixpak/gui.nix
          ../../lib/nixpak/network.nix
        ];

        app.package = nagram;
        app.binPath = "bin/Nagram";
        flatpak.appId = "xyz.nextalone.nagram.desktop";

        bubblewrap.bind.rw = [
          (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/NagramDesktop"))
          # 下載路徑須指向此目錄,沙箱內家目錄為 tmpfs,存他處關閉即遺失。
          (sloth.mkdir (sloth.concat' sloth.xdgDownloadDir "/Telegram"))
        ];
      };
  };
in
{
  options.desktop'.nagram.enable = lib.mkEnableOption "the Nagram Telegram client";

  config = lib.mkIf cfg.enable {
    # env 將桌面捷徑與 D-Bus 服務檔的執行檔替換為沙箱版本。
    hm'.home.packages = [ sandboxed.config.env ];

    # 工作階段與設定(tdata 等同帳號登入權限)。
    preservation'.user.directories = [
      {
        directory = ".local/share/NagramDesktop";
        mode = "0700";
      }
    ];
  };
}
