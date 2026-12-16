{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.zed;
  theme = config.desktop'.theme;
in
{
  options.desktop'.zed.enable = lib.mkEnableOption "the Zed editor";

  config = lib.mkIf cfg.enable {
    hm'.programs.zed-editor = {
      enable = true;

      # 名稱取自 zed-industries/extensions。
      extensions = [
        "catppuccin"
        "catppuccin-icons"
        "git-firefly"
        "nix"
        "toml"
      ];

      # 與既有 settings.json 合併,同名鍵以此為準。
      userSettings = {
        auto_update = false;

        telemetry = {
          diagnostics = false;
          metrics = false;
        };

        base_keymap = "Zed";
        hour_format = "hour24";

        # 停用全域信任以防開啟惡意倉庫直接啟動語言或 MCP 伺服器;須明寫 false(合併不刪既有鍵)。
        session.trust_all_worktrees = false;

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

        ui_font_family = theme.fonts.ui;
        agent_ui_font_family = theme.fonts.ui;

        buffer_font_family = theme.fonts.mono;
        buffer_font_size = 14;
        cursor_blink = false;

        # 專案與 Git 面板放左側,Agent 放右側(Zed 1.24 預設相反)。
        project_panel.dock = "left";
        git_panel.dock = "left";
        agent = {
          dock = "right";
          threads_sidebar.position = "right";
        };

        terminal = {
          dock = "bottom";
          font_family = theme.fonts.mono;
          font_size = 14;
          blinking = "off";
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
              "rust-analyzer"
              "vtsls"
              "package-version-server"
            ]
            (_: {
              binary.path_lookup = true;
            });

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
