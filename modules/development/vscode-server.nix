{
  config,
  lib,
  ...
}:
let
  cfg = config.development'.vscode-server;
in
{
  options.development'.vscode-server.enable = lib.mkEnableOption "VS Code Remote-SSH server support";

  config = lib.mkIf cfg.enable {
    # Remote-SSH 會在遠端下載預編譯的 node 與擴充套件二進位,須透過 nix-ld 提供動態連結器與常用函式庫。
    programs.nix-ld.enable = true;

    preservation'.user.directories = [
      {
        directory = ".vscode-server";
        mode = "0700";
      }
    ];
  };
}
