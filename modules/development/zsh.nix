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

      # compinit 與歷史存檔都以 rename() 寫入,單檔 bind 掛載會導致 EBUSY,
      # 因此改放在整目錄持久化的 ~/.cache/zsh 與 ~/.local/state/zsh。
      completionInit = ''
        mkdir -p "$HOME/.cache/zsh"
        autoload -U compinit && compinit -d "$HOME/.cache/zsh/.zcompdump"
      '';

      history.path = "${config.hm'.xdg.stateHome}/zsh/history";

      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;
    };

    preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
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
