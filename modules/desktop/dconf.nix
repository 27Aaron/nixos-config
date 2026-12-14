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
      # gsettings 需要 org.gnome.desktop.interface schema(Noctalia 用它同步 color-scheme)。
      environment.systemPackages = [
        pkgs.glib.bin
        pkgs.gsettings-desktop-schemas
      ];
      environment.pathsToLink = [ "/share/glib-2.0/schemas" ];

      # GTK 應用與 Nautilus 執行期狀態(非宣告式,無法重建)。
      preservation'.user.directories = [
        {
          directory = ".config/dconf";
          mode = "0700";
        }
      ];
    })
  ];
}
