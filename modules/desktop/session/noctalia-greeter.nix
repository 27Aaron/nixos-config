{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.noctalia-greeter;
  cursor = config.desktop'.cursor;
  greeterUser = config.services.greetd.settings.default_session.user;
  greeterGroup =
    let
      group = config.users.users.${greeterUser}.group or "";
    in
    if group != "" then group else "greeter";
in
{
  options.desktop'.noctalia-greeter = {
    enable = lib.mkEnableOption "the Noctalia greeter login manager";
  };

  config = lib.mkIf cfg.enable {
    services.displayManager.noctalia-greeter = {
      enable = true;
    }
    // lib.optionalAttrs cursor.enable {
      settings.cursor.size = cursor.size;
      cursorTheme = {
        inherit (cursor) package name;
      };
    };

    # 与上游 noctalia-greeter 模块的 tmpfiles 规则一致，避免 duplicate notice；保留 Sync 状态与壁纸。
    preservation'.os.directories = [
      {
        directory = "/var/lib/noctalia-greeter";
        user = greeterUser;
        group = greeterGroup;
        mode = "0750";
      }
    ];
  };
}
