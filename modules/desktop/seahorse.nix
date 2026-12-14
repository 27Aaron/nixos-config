{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.seahorse;
in
{
  options.desktop'.seahorse.enable = lib.mkEnableOption "Seahorse keyring manager";

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      hm'.home.packages = [ pkgs.seahorse ];
    })

    # 依最終服務狀態判斷(niri 等上游桌面模組亦可能啟用)。
    (lib.mkIf (cfg.enable || config.services.gnome.gnome-keyring.enable) {
      preservation'.user.directories = [
        {
          directory = ".local/share/keyrings";
          mode = "0700";
        }
      ];
    })
  ];
}
