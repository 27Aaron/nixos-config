{ config, ... }:
{
  hm'.programs.zsh = {
    enable = true;

    # compinit 與歷史檔以 rename() 寫入(單檔 bind mount 會報 EBUSY),集中至持久化目錄。
    completionInit = ''
      mkdir -p "$HOME/.cache/zsh"
      autoload -U compinit && compinit -d "$HOME/.cache/zsh/.zcompdump"
    '';

    history.path = "${config.hm'.xdg.stateHome}/zsh/history";

    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
  };

  # 系統層未啟用 programs.zsh,上游只在開啟時連結 /share/zsh;系統 profile 的套件補全因此缺席。
  # 不以啟用系統層 zsh 代替:/etc/zshrc 會重複執行 compinit,使用者層設定仍交由 Home Manager。
  environment.pathsToLink = [ "/share/zsh" ];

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
}
