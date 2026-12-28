{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.noctalia;
in
{
  options.desktop'.noctalia = {
    enable = lib.mkEnableOption "Noctalia desktop shell";
  };

  config = lib.mkIf cfg.enable {
    programs.noctalia = {
      enable = true;
      systemd.enable = true;
    };

    # 主配置由 Noctalia UI 管理，此处仅声明 GTK 明暗 templates；UI 的 settings.toml 优先，界面改动会覆盖此文件。
    hm'.xdg.configFile."noctalia/templates.toml" = lib.mkIf config.desktop'.theme.enable {
      text = ''
        [theme]
        sync_color_scheme = true

        [theme.templates]
        enable_builtin_templates = true
        builtin_ids = [ "gtk3", "gtk4" ]
      '';
    };

    preservation'.user.directories = [
      ".config/noctalia"
      ".local/state/noctalia"
      ".local/share/noctalia"
      ".cache/noctalia"
    ];
  };
}
