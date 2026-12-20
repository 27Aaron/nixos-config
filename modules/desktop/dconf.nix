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
      # Home Manager 寫入 dconf 需要系統側支援。
      programs.dconf.enable = true;
    })

    (lib.mkIf config.programs.dconf.enable {
      # 讓終端手動呼叫 gsettings 時也能找到 org.gnome.desktop.interface 等桌面 schema。
      environment.systemPackages = [
        pkgs.glib.bin
        pkgs.gsettings-desktop-schemas
      ];
      environment.sessionVariables.XDG_DATA_DIRS = [
        (pkgs.glib.getSchemaDataDirPath pkgs.gsettings-desktop-schemas)
      ];

      # GTK 應用與檔案總管執行期狀態(非宣告式,無法重建)。
      preservation'.user.directories = [
        {
          directory = ".config/dconf";
          mode = "0700";
        }
      ];
    })
  ];
}
