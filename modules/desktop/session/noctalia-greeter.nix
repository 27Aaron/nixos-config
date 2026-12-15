{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.noctalia-greeter;
in
{
  options.desktop'.noctalia-greeter = {
    enable = lib.mkEnableOption "the Noctalia greeter login manager";
  };

  config = lib.mkIf cfg.enable {
    services.displayManager.noctalia-greeter = {
      enable = true;
      settings.cursor.size = 24;
    }
    // lib.optionalAttrs config.desktop'.pointer-cursor.enable {
      cursorTheme = {
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Ice";
      };
    };

    # 與上游 noctalia-greeter 模組的 tmpfiles 規則一致,避免 duplicate notice;
    # 保留 Sync 狀態與桌布供重開機後使用。
    preservation'.os.directories = [
      {
        directory = "/var/lib/noctalia-greeter";
        user = "greeter";
        group = "greeter";
        mode = "0750";
      }
    ];
  };
}
