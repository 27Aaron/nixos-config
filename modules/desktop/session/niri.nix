{
  config,
  lib,
  pkgs,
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

      # Niri 25.08+ 會於 X11 程式連線時自動從 PATH 按需啟動 xwayland-satellite,
      # 不可另外啟用獨立的 xwayland-satellite.service 以免衝突。
      environment.systemPackages = [
        pkgs.wl-clipboard
        pkgs.xwayland-satellite
      ];

      # 讓 Electron 程式與瀏覽器預設走原生 Wayland。
      environment.sessionVariables.NIXOS_OZONE_WL = "1";
    })

    # 依最終狀態判斷;設定由使用者直接編輯,不由 Nix 生成。
    (lib.mkIf config.programs.niri.enable {
      preservation'.user.directories = [
        {
          directory = ".config/niri";
          mode = "0700";
        }
      ];
    })
  ];
}
