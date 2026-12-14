{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.chrome;
in
{
  options.desktop'.chrome.enable = lib.mkEnableOption "Google Chrome";

  config = lib.mkIf cfg.enable {
    hm'.home.packages = [ pkgs.google-chrome ];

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
