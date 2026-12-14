{ config, lib, ... }:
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

    # GTK 應用與 Nautilus 執行時寫入的狀態;未以 dconf.settings 宣告,無法由設定重建。
    (lib.mkIf (config.hardware'.persistence.enable && (cfg.enable || config.programs.dconf.enable)) {
      preservation'.user.directories = [
        {
          directory = ".config/dconf";
          mode = "0700";
        }
      ];
    })
  ];
}
