{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.dsh-desktop;

  dsh-desktop = inputs.nur-packages.packages.${pkgs.stdenv.hostPlatform.system}.dsh-desktop;
in
{
  options.desktop'.dsh-desktop.enable = lib.mkEnableOption "the DeepSeek dsh desktop app";

  # 需直接讀寫使用者的程式碼工作區,不放進 nixpak 沙箱。
  config = lib.mkIf cfg.enable {
    hm'.home.packages = [ dsh-desktop ];

    preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
      {
        directory = ".config/@deepseek-ai/dsh-desktop";
        mode = "0700";
      }
    ];
  };
}
