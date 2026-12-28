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

    # 避免与 gnome-keyring.nix 重复声明持久化。
    (lib.mkIf (cfg.enable && !config.services.gnome.gnome-keyring.enable) {
      preservation'.user.directories = [ ".local/share/keyrings" ];
    })
  ];
}
