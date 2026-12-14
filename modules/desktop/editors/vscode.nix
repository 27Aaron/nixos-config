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
        # 開啟不信任的倉庫時維持工作區信任提示;因 .config/Code 持久化,必須在
        # Nix 裡明確釘住 true,否則在 UI 關閉後會跨重開機保留。
        userSettings."security.workspace.trust.enabled" = true;

        extensions = [
          pkgs.vscode-extensions.jnoortheen.nix-ide

          pkgs.vscode-extensions.arrterian.nix-env-selector
          pkgs.vscode-extensions.mkhl.direnv

          pkgs.vscode-extensions.catppuccin.catppuccin-vsc
          pkgs.vscode-extensions.pkief.material-icon-theme
        ];
      };
    };

    preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
      {
        directory = ".config/Code";
        mode = "0700";
      }
      ".vscode"
      ".vscode-shared"
    ];
  };
}
