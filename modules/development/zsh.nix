{ config, lib, ... }:
let
  cfg = config.development'.zsh;
in
{
  options.development'.zsh.enable = lib.mkEnableOption "the Zsh interactive shell";

  config = lib.mkIf cfg.enable {
    hm'.programs.zsh = {
      enable = true;
      enableCompletion = true;

      # compinit 與歷史檔以 rename() 寫入(單檔 bind mount 會報 EBUSY),集中至持久化目錄。
      completionInit = ''
        mkdir -p "$HOME/.cache/zsh"
        autoload -U compinit && compinit -d "$HOME/.cache/zsh/.zcompdump"
      '';

      history.path = "${config.hm'.xdg.stateHome}/zsh/history";

      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;
    };

    preservation'.user.directories = [
      {
        directory = ".cache/zsh";
        mode = "0700";
      }
      {
        directory = ".local/state/zsh";
        mode = "0700";
      }
    ];
  };
}
