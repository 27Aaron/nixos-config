{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.firefox;
in
{
  options.desktop'.firefox.enable = lib.mkEnableOption "Firefox";

  config = lib.mkIf cfg.enable {
    hm'.home.packages = [ pkgs.firefox ];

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
