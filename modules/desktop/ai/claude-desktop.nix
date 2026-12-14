{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.claude-desktop;

  claude-desktop = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop;
in
{
  options.desktop'.claude-desktop.enable = lib.mkEnableOption "Claude Desktop";

  # 需透過本機 MCP 存取專案與本機工具,不放進 nixpak 沙箱。
  config = lib.mkIf cfg.enable {
    hm'.home.packages = [ claude-desktop ];

    preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
      {
        directory = ".config/Claude";
        mode = "0700";
      }
    ];
  };
}
