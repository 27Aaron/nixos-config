{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.dconf;
in
{
  options.desktop'.dconf.enable = lib.mkEnableOption "dconf database support";

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      # Home Manager 写入 dconf 需启用系统侧支持。
      programs.dconf.enable = true;
    })

    (lib.mkIf config.programs.dconf.enable {
      # 让终端手动调用 gsettings 时也能找到 org.gnome.desktop.interface 等桌面 schema。
      environment.systemPackages = [
        pkgs.glib.bin
        pkgs.gsettings-desktop-schemas
      ];
      environment.sessionVariables.XDG_DATA_DIRS = [
        (pkgs.glib.getSchemaDataDirPath pkgs.gsettings-desktop-schemas)
      ];

      # GTK 应用与文件管理器运行时状态（非声明式，无法重建）。
      preservation'.user.directories = [ ".config/dconf" ];
    })
  ];
}
