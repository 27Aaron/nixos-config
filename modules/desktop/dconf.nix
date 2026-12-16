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
      # gsettings 需要 org.gnome.desktop.interface schema(Noctalia 用它同步 color-scheme);
      # glib 的 setup-hook 將 schema 移至 share/gsettings-schemas/<name>,須透過 XDG_DATA_DIRS 暴露。
      environment.systemPackages = [
        pkgs.glib.bin
        pkgs.gsettings-desktop-schemas
      ];
      environment.sessionVariables.XDG_DATA_DIRS = [
        "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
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
