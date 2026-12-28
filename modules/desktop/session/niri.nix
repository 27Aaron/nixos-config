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

      # Niri 25.08+ 会在 X11 程序连接时按需从 PATH 启动 xwayland-satellite，
      # 不可再启用独立的 xwayland-satellite.service 以免冲突。
      environment.systemPackages = [
        pkgs.wl-clipboard
        pkgs.xwayland-satellite
      ];

      # 让 Electron 应用与浏览器默认走原生 Wayland。
      environment.sessionVariables.NIXOS_OZONE_WL = "1";
    })

    # 按最终状态判断；配置由用户直接编辑，不由 Nix 生成。
    (lib.mkIf config.programs.niri.enable {
      preservation'.user.directories = [ ".config/niri" ];
    })
  ];
}
