{ config, lib, ... }:
let
  cfg = config.profiles'.development;
in
{
  options.profiles'.development.enable = lib.mkEnableOption "the development toolchain and agent profile";

  config = lib.mkIf cfg.enable {
    development' = {
      cli.enable = lib.mkDefault true;
      zsh.enable = lib.mkDefault true;
      project-env.enable = lib.mkDefault true;
      toolchain.enable = lib.mkDefault true;
      claude-code.enable = lib.mkDefault true;
      dsh.enable = lib.mkDefault true;
    };

    # 僅在桌面主機自動啟用圖形編輯器,無頭開發伺服器保持純命令列環境。
    desktop' = lib.mkIf config.profiles'.desktop.enable {
      zed.enable = lib.mkDefault true;
      vscode.enable = lib.mkDefault true;
    };
  };
}
