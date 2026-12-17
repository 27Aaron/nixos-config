{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.development'.antigravity-cli;

  antigravity-cli = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-cli;
in
{
  options.development'.antigravity-cli.enable = lib.mkEnableOption "Google Antigravity CLI (agy)";

  config = lib.mkIf cfg.enable {
    hm'.home.packages = [ antigravity-cli ];

    preservation'.user.directories = [
      {
        directory = ".gemini";
        mode = "0700";
      }
    ];
  };
}
