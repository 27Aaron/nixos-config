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

    # 避免與 gnome-keyring.nix 重複宣告持久化。
    (lib.mkIf (cfg.enable && !config.services.gnome.gnome-keyring.enable) {
      preservation'.user.directories = [
        {
          directory = ".local/share/keyrings";
          mode = "0700";
        }
      ];
    })
  ];
}
