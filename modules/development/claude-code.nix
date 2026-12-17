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
  claudeConfigDir = "${config.user'.home}/.claude";
in
{
  options.development'.claude-code.enable = lib.mkEnableOption "Claude Code";

  config = lib.mkIf cfg.enable {
    hm' = {
      home = {
        packages = [ claude-code ];

        shellAliases.cc = "claude --permission-mode auto";

        # 預設 ~/.claude.json 以 rename() 寫入(單檔 bind mount 會報 EBUSY),改集中於 ~/.claude。
        sessionVariables.CLAUDE_CONFIG_DIR = claudeConfigDir;
      };

      # systemd --user 不載入 shell profile,同步寫入 environment.d。
      systemd.user.sessionVariables.CLAUDE_CONFIG_DIR = claudeConfigDir;
    };

    preservation'.user.directories = [
      {
        directory = ".claude";
        mode = "0700";
      }
    ];
  };
}
