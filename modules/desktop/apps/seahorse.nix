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

    # gnome-keyring 未啟用時才由此模組補上持久化,避免與 gnome-keyring.nix 重複。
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
