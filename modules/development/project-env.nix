{
  config,
  lib,
  ...
}:
let
  cfg = config.development'.project-env;
in
{
  options.development'.project-env.enable = lib.mkEnableOption "project environments with direnv, mise and uv";

  config = lib.mkIf cfg.enable {
    hm'.programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
      config.global.hide_env_diff = true;
    };

    # 僅管理專案層級版本,全域工具鏈見 toolchain.nix。
    hm'.programs.mise.enable = true;

    # nixpkgs 的 uv 已內建 fish/zsh 靜態補全。
    hm'.programs.uv.enable = true;

    # 保留下載快取,避免重開機後重新抓取。
    preservation'.user.directories = [
      ".local/share/direnv"
      # 全域 mise 設定(mise use -g)位於 XDG 設定目錄,同樣需要保留。
      ".config/mise"
      ".local/share/mise"
      ".cache/mise"
      ".local/share/uv"
      ".cache/uv"
    ];
  };
}
