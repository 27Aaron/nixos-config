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

      # nix-direnv 3.x 把每個專案的 GC root 放在 direnv_layout_dir 底下,預設是
      # 專案內的 .direnv;根目錄是 tmpfs,重開機後每個專案環境都要重建。改放到
      # 家目錄的快取,再由下面的 preservation 登記跨開機保留。
      stdlib = ''
        : ''${XDG_CACHE_HOME:=$HOME/.cache}
        declare -A direnv_layout_dirs
        direnv_layout_dir() {
          echo "''${direnv_layout_dirs[$PWD]:=$(
            echo -n "$XDG_CACHE_HOME/direnv/layouts/"
            echo -n "$PWD" | sha1sum | cut -d ' ' -f 1
          )}"
        }
      '';
    };

    # mise 只管專案層級的工具版本,全域版本見 toolchain.nix。
    hm'.programs.mise = {
      enable = true;
    };

    hm'.programs.uv.enable = true;

    hm'.programs.fish.interactiveShellInit = ''
      uv generate-shell-completion fish | source
      uvx --generate-shell-completion fish | source
    '';

    hm'.programs.zsh.initContent = ''
      eval "$(uv generate-shell-completion zsh)"
      eval "$(uvx --generate-shell-completion zsh)"
    '';

    # 下載快取與 direnv 的 layout 不在 share 目錄。tmpfs 根目錄不登記的話,
    # 重開機就整份重抓、每個專案環境都要重建。
    preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
      ".local/share/direnv"
      ".cache/direnv/layouts"
      ".local/share/mise"
      ".cache/mise"
      ".local/share/uv"
      ".cache/uv"
    ];
  };
}
