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
    hm' = {
      home = {
        packages = [ claude-code ];

        # auto 模式僅放行低風險動作;不用 bypassPermissions 以免提示注入直接執行指令。
        shellAliases = {
          cc = "claude --permission-mode auto";
        };

        # 設定檔以暫存檔加 rename() 寫入(單檔 bind mount 會報 EBUSY),集中至 ~/.claude 目錄。
        sessionVariables.CLAUDE_CONFIG_DIR = "$HOME/.claude";
      };

      # systemd --user 與圖形會話不載入 shell profile,同步寫入 environment.d。
      systemd.user.sessionVariables.CLAUDE_CONFIG_DIR = "$HOME/.claude";
    };

    preservation'.user.directories = [
      {
        directory = ".claude";
        mode = "0700";
      }
    ];
  };
}
