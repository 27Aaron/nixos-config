{
  config,
  lib,
  ...
}:
let
  cfg = config.development'.helix;
in
{
  options.development'.helix = {
    enable = lib.mkEnableOption "the Helix terminal editor";

    defaultEditor = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Set hx as the default EDITOR and VISUAL.";
    };
  };

  config = lib.mkIf cfg.enable {
    hm'.programs.helix = {
      enable = true;
      inherit (cfg) defaultEditor;

      settings = {
        theme = "catppuccin_mocha";

        editor = {
          auto-format = true;
          bufferline = "multiple";
          color-modes = true;
          cursorline = true;
          end-of-line-diagnostics = "hint";
          line-number = "relative";
          true-color = true;

          cursor-shape = {
            insert = "bar";
            normal = "block";
            select = "underline";
          };

          indent-guides.render = true;

          file-picker.hidden = false;

          lsp = {
            display-inlay-hints = true;
            display-progress-messages = true;
          };

          soft-wrap.enable = true;

          statusline = {
            left = [
              "mode"
              "spinner"
              "version-control"
              "file-name"
              "read-only-indicator"
              "file-modification-indicator"
            ];
            right = [
              "workspace-diagnostics"
              "diagnostics"
              "selections"
              "register"
              "position"
              "position-percentage"
              "file-type"
              "file-encoding"
              "file-line-ending"
            ];
            mode = {
              normal = "NORMAL";
              insert = "INSERT";
              select = "SELECT";
            };
          };
        };
      };

      # file-picker.hidden = false 會一併掃描 .git/,明確排除避免污染檔案選擇器。
      ignores = [ ".git/" ];

      languages = {
        language-server.rust-analyzer.config = {
          cargo.targetDir = true;
        };

        language = [
          {
            name = "nix";
            language-servers = [ "nixd" ];
            formatter = {
              command = "nixfmt";
              args = [ "-" ];
            };
            auto-format = true;
          }
        ];
      };
    };
  };
}
