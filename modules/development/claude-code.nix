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

        # 默认 ~/.claude.json 用 rename() 写入（单文件 bind mount 会报 EBUSY），集中到 ~/.claude。
        sessionVariables.CLAUDE_CONFIG_DIR = claudeConfigDir;
      };

      # systemd --user 不加载 shell profile，同步写入 environment.d。
      systemd.user.sessionVariables.CLAUDE_CONFIG_DIR = claudeConfigDir;
    };

    preservation'.user.directories = [ ".claude" ];
  };
}
