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
      # Firefox 147 起新 profile 走 XDG_CONFIG_HOME；~/.mozilla 存在会退回旧路径，不要创建或持久化。
      ".config/mozilla"
      # 缓存放持久卷，避免占用 tmpfs（可超 1G）。
      ".cache/mozilla"
    ];
  };
}
