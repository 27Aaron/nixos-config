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

        # 須明寫 false:HM 合併 userSettings 不刪既有鍵,避免 UI 曾開啟後持續生效。
        session.trust_all_worktrees = false;

        buffer_font_size = 14;
        cursor_blink = false;

        # 覆蓋 Zed 1.24 起對調的預設面板位置。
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

        # 優先使用 PATH 上的語言伺服器,Zed 自行下載的二進位在 NixOS 上通常無法執行。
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
              # 獨立 target 子目錄,避免與終端 cargo 搶佔建置目錄檔案鎖。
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
            # 從 stdin 讀取須明確傳入 '-'。
            arguments = [ "-" ];
          };
          format_on_save = "on";
          tab_size = 2;
        };
      }
      // lib.optionalAttrs theme.enable {
        theme = {
          mode = "system";
          dark = "Catppuccin ${theme.flavorTitle}";
          light = "Catppuccin ${theme.lightFlavorTitle}";
        };
        icon_theme = {
          mode = "system";
          dark = "Catppuccin ${theme.flavorTitle}";
          light = "Catppuccin ${theme.lightFlavorTitle}";
        };
      }
      // lib.optionalAttrs fonts.enable {
        ui_font_family = fonts.ui;
        agent_ui_font_family = fonts.ui;
        buffer_font_family = fonts.mono;
      };
    };

    preservation'.user.directories = [
      {
        directory = ".config/zed";
        mode = "0700";
      }
      {
        directory = ".local/share/zed";
        mode = "0700";
      }
    ];
  };
}
