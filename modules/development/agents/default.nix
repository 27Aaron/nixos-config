{ config, lib, ... }:
let
  usesLlmAgents =
    config.development'.claude-code.enable
    || config.development'.dsh.enable
    || config.desktop'.claude-desktop.enable
    || config.desktop'.dsh-desktop.enable;
in
{
  imports = [
    ./claude-code.nix
    ./dsh.nix
  ];

  # 只在使用 llm-agents 套件的主機加入 numtide 快取,縮小無頭 VM 的信任面。
  config = lib.mkIf usesLlmAgents {
    nix.settings = {
      extra-substituters = [ "https://cache.numtide.com" ];
      extra-trusted-public-keys = [
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
    };
  };
}
