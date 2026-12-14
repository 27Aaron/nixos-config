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

    # mise 只管專案層級的工具版本,全域版本見 toolchain.nix。
    hm'.programs.mise.enable = true;

    # nixpkgs 的 uv 已內建 fish 與 zsh 的靜態補全,不必在每次開 shell 時重新產生。
    hm'.programs.uv.enable = true;

    # 下載快取不在 share 目錄。tmpfs 根目錄不登記的話,重開機就整份重抓。
    preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
      ".local/share/direnv"
      ".local/share/mise"
      ".cache/mise"
      ".local/share/uv"
      ".cache/uv"
    ];
  };
}
