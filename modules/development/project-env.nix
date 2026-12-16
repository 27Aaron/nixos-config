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
    hm'.programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
      config.global.hide_env_diff = true;
    };

    # nixpkgs 的 uv 已內建 fish/zsh 靜態補全。
    hm'.programs.uv.enable = true;

    # 保留 direnv 與 uv 的快取與資料,避免重開機後重新抓取。
    preservation'.user.directories = [
      ".local/share/direnv"
      ".local/share/uv"
      ".cache/uv"
    ];
  };
}
