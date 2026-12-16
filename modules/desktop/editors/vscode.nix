{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.vscode;
in
{
  options.desktop'.vscode.enable = lib.mkEnableOption "Visual Studio Code";

  config = lib.mkIf cfg.enable {
    hm'.programs.vscode = {
      enable = true;

      profiles.default = {
        # HM 預設把 settings.json 做成唯讀連結;改為可變才能在 UI 改設定,
        # 宣告的鍵於 activation 合併時仍優先。
        mutableUserSettings = true;

        # Nix 管理套件,停用更新檢查;不自動更新擴充。
        enableUpdateCheck = false;
        enableExtensionUpdateCheck = false;

        userSettings = {
          # 工作區信任提示維持開啟;宣告值會覆蓋 UI 的改動。
          "security.workspace.trust.enabled" = true;
          "extensions.autoUpdate" = false;
          "telemetry.telemetryLevel" = "off";
        };

        extensions = [
          pkgs.vscode-extensions.jnoortheen.nix-ide

          pkgs.vscode-extensions.arrterian.nix-env-selector
          pkgs.vscode-extensions.mkhl.direnv

          pkgs.vscode-extensions.catppuccin.catppuccin-vsc
          pkgs.vscode-extensions.pkief.material-icon-theme
        ];
      };
    };

    preservation'.user.directories = [
      {
        directory = ".config/Code";
        mode = "0700";
      }
      ".vscode"
      ".vscode-shared"
    ];
  };
}
