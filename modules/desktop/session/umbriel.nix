{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.umbriel;
in
{
  options.desktop'.umbriel = {
    enable = lib.mkEnableOption "the Umbriel Wayland compositor";
  };

  config = lib.mkIf cfg.enable {
    programs.umbriel.enable = true;

    # 設定由使用者直接編輯,不由 Nix 生成。
    preservation'.user.directories = [
      ".config/umbriel"
    ];
  };
}
