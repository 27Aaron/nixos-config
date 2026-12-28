{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.zed;
  fonts = config.desktop'.fonts;
  theme = config.desktop'.theme;
in
{
  options.desktop'.zed.enable = lib.mkEnableOption "the Zed editor";

  config = lib.mkIf cfg.enable {
    hm'.programs.zed-editor = {
      enable = true;

      extensions = [
        "catppuccin"
        "catppuccin-icons"
        "git-firefly"
        "nix"
        "toml"
      ];

      userSettings = {
        auto_update = false;

        telemetry = {
          diagnostics = false;
          metrics = false;
        };

        base_keymap = "Zed";
        hour_format = "hour24";

        # 显式写 false：HM 合并 userSettings 不删已有键，防止 UI 曾开启后持续生效。
        session.trust_all_worktrees = false;

        buffer_font_size = 14;
        cursor_blink = false;

        # 覆盖 Zed 1.24 起对调的默认面板位置。
        project_panel.dock = "left";
        git_panel.dock = "left";
        agent = {
          dock = "right";
          threads_sidebar.position = "right";
        };

        terminal = {
          dock = "bottom";
          font_size = 14;
          blinking = "off";
        }
        // lib.optionalAttrs fonts.enable {
          font_family = fonts.mono;
        };

        load_direnv = "shell_hook";

        # 优先用 PATH 中的语言服务器，Zed 自下载的二进制在 NixOS 上通常无法运行。
        lsp =
          lib.genAttrs
            [
              "nixd"
              "basedpyright"
              "ruff"
              "gopls"
              "vtsls"
              "package-version-server"
            ]
            (_: {
              binary.path_lookup = true;
            })
          // {
            rust-analyzer = {
              binary.path_lookup = true;
              # 独立 target 子目录，避免与终端 cargo 争抢构建目录文件锁。
              initialization_options.cargo.targetDir = true;
            };
          };

        languages.Nix = {
          language_servers = [
            "nixd"
            "!nil"
          ];
          formatter.external = {
            command = "nixfmt";
            # 从 stdin 读取须显式传入 '-'。
            arguments = [ "-" ];
          };
          format_on_save = "on";
          tab_size = 2;
        };
      }
      // lib.optionalAttrs theme.enable (
        let
          catppuccin = {
            mode = "system";
            dark = "Catppuccin ${theme.flavorTitle}";
            light = "Catppuccin ${theme.lightFlavorTitle}";
          };
        in
        {
          theme = catppuccin;
          icon_theme = catppuccin;
        }
      )
      // lib.optionalAttrs fonts.enable {
        ui_font_family = fonts.ui;
        agent_ui_font_family = fonts.ui;
        buffer_font_family = fonts.mono;
      };
    };

    preservation'.user.directories = [
      ".config/zed"
      ".local/share/zed"
    ];
  };
}
