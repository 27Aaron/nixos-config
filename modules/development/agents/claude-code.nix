{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.development'.claude-code;

  claude-code = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code;
in
{
  options.development'.claude-code.enable = lib.mkEnableOption "Claude Code";

  config = lib.mkIf cfg.enable {
    hm'.home.packages = [ claude-code ];

    # auto 模式逐一審查動作:例行操作直接放行,有風險的會被擋下。不用
    # bypassPermissions,它完全不檢查,倉庫或網頁裡的提示注入可以直接執行指令。
    hm'.home.shellAliases = {
      cc = "claude --permission-mode auto";
    };

    # Claude Code 以暫存檔加 rename() 寫入設定檔,單檔 bind mount 會以 EBUSY
    # 失敗;把設定收進已持久化的 0700 目錄 ~/.claude。
    hm'.home.sessionVariables.CLAUDE_CONFIG_DIR = "$HOME/.claude";

    preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
      {
        directory = ".claude";
        mode = "0700";
      }
    ];
  };
}
