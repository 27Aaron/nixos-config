{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.telegram;
  nixpak = import ../../../lib/nixpak { inherit inputs pkgs; };

  sandboxed = nixpak.mkGuiApp {
    config =
      { sloth, ... }:
      {
        app.package = pkgs.telegram-desktop;
        app.binPath = "bin/Telegram";
        flatpak.appId = "org.telegram.desktop";

        bubblewrap.bind.rw = [
          (sloth.mkdir (sloth.concat' sloth.xdgDataHome "/TelegramDesktop"))
          # 下載路徑須指向此目錄,沙箱內家目錄為 tmpfs,存他處關閉即遺失。
          (sloth.mkdir sloth.xdgDownloadDir)
        ];
      };
  };
in
{
  options.desktop'.telegram.enable = lib.mkEnableOption "the official Telegram Desktop client";

  config = lib.mkIf cfg.enable {
    # env 將桌面捷徑與 D-Bus 服務檔的執行檔替換為沙箱版本。
    hm'.home.packages = [ sandboxed ];

    # 工作階段與設定(tdata 等同帳號登入權限)。
    preservation'.user.directories = [
      {
        directory = ".local/share/TelegramDesktop";
        mode = "0700";
      }
    ];
  };
}
