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

      systemd = {
        enable = true;
        target = "graphical-session.target";
      };
    };

    # 設定由 Noctalia 介面管理;只有 GTK 亮暗 templates 由 Nix 宣告。
    # UI 的 settings.toml 優先,若在介面改過 templates 會蓋過此檔。
    # 若 palette 不是 Catppuccin,GTK/Qt 會與 Zed/kitty 的配色不一致。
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
      {
        directory = ".config/noctalia";
        mode = "0700";
      }
      {
        directory = ".local/state/noctalia";
        mode = "0700";
      }
      {
        directory = ".local/share/noctalia";
        mode = "0700";
      }
      {
        directory = ".cache/noctalia";
        mode = "0700";
      }
    ];
  };
}
