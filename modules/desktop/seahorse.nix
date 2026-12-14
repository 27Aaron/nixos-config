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

    # gnome-keyring 也可能由 niri 等上游桌面模組啟用,依最終狀態決定持久化。
    (lib.mkIf
      (config.hardware'.persistence.enable && (cfg.enable || config.services.gnome.gnome-keyring.enable))
      {
        preservation'.user.directories = [
          {
            directory = ".local/share/keyrings";
            mode = "0700";
          }
        ];
      }
    )
  ];
}
