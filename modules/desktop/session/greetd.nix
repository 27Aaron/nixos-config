{
  config,
  lib,
  pkgs,
  vars,
  ...
}:
let
  cfg = config.desktop'.greetd;
in
{
  options.desktop'.greetd = {
    enable = lib.mkEnableOption "the greetd login manager with tuigreet";

    sessionCommand = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "niri-session";
      description = "Command Tuigreet runs after login; must be set when greetd is enabled.";
    };

    autoLogin = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Log in without the greeter. Requires sessionCommand.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.sessionCommand != null;
        message = "desktop'.greetd.sessionCommand must be set when greetd is enabled";
      }
    ];

    services.greetd = {
      enable = true;
      useTextGreeter = true;
      settings = {
        default_session.command = lib.mkIf (
          cfg.sessionCommand != null
        ) "${lib.getExe pkgs.tuigreet} --remember --time --cmd ${lib.escapeShellArg cfg.sessionCommand}";

        # 缺少 sessionCommand 由上方斷言攔截。
        initial_session = lib.mkIf (cfg.autoLogin && cfg.sessionCommand != null) {
          command = cfg.sessionCommand;
          user = vars.username;
        };
      };
    };

    # tuigreet --remember 會保存上次使用者與工作階段。
    preservation'.os.directories = [
      {
        directory = "/var/cache/tuigreet";
        user = "greeter";
        group = "greeter";
        # 須與上游 greetd 的 tmpfiles 規則一致(mode "-"),否則會重複;見 WA-030。
        mode = "-";
      }
    ];
  };
}
