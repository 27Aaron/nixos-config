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
    environment.sessionVariables.MOZ_ENABLE_WAYLAND = "1";

    hm'.home.packages = [ pkgs.firefox ];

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
