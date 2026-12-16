{
  config,
  lib,
  ...
}:
let
  cfg = config.development'.project-env;
in
{
  options.development'.project-env.enable = lib.mkEnableOption "project environments with direnv and uv";

  config = lib.mkIf cfg.enable {
    hm' = {
      programs = {
        direnv = {
          enable = true;
          nix-direnv.enable = true;
          config.global.hide_env_diff = true;
        };

        # nixpkgs 的 uv 已內建 fish/zsh 靜態補全。
        uv.enable = true;
      };

      # NixOS 與 Home Manager 預設不將 .local/bin 加入 PATH;uv tool install 的執行檔位於此。
      home.sessionPath = [ "$HOME/.local/bin" ];
    };

    # 保留 direnv 與 uv 的快取、資料及工具執行檔,避免重開機後重新抓取或遺失。
    preservation'.user.directories = [
      ".local/bin"
      {
        directory = ".local/share/direnv";
        mode = "0700";
      }
      ".local/share/uv"
      ".cache/uv"
    ];
  };
}
