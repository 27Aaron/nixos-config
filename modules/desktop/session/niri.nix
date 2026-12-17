{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.niri;
in
{
  options.desktop'.niri = {
    enable = lib.mkEnableOption "the Niri scrollable-tiling Wayland compositor";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      programs.niri.enable = true;

      # 讓 Electron 程式與瀏覽器預設走原生 Wayland。
      environment.sessionVariables.NIXOS_OZONE_WL = "1";
    })

    # 依最終狀態判斷(iNiR 等上游模組亦可能啟用);設定由使用者與 iNiR 直接維護。
    (lib.mkIf config.programs.niri.enable {
      preservation'.user.directories = [
        ".config/niri"
      ];
    })
  ];
}
