{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.magpie;

  magpie = inputs.magpie.packages.${pkgs.stdenv.hostPlatform.system}.magpie;
in
{
  options.desktop'.magpie.enable = lib.mkEnableOption "magpie and its tray service";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.services'.magpie.enable;
        message = "desktop'.magpie conflicts with services'.magpie (both define systemd user service magpie).";
      }
    ];

    hm'.home.packages = [ magpie ];

    # 系統匣程式兼任本機閘道,關閉視窗仍須背景常駐。
    hm'.systemd.user.services.magpie = {
      Unit = {
        Description = "magpie menu bar and local model gateway";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };

      Service = {
        ExecStart = "${lib.getExe magpie} tray";
        Restart = "on-failure";
        RestartSec = 3;
        RestartSteps = 5;
        RestartMaxDelaySec = "1min";
        NoNewPrivileges = true;
        UMask = "0077";
        LockPersonality = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        SystemCallArchitectures = "native";
      };

      Install.WantedBy = [ "graphical-session.target" ];
    };

    preservation'.user.directories = [
      {
        directory = ".config/magpie";
        mode = "0700";
      }
      {
        directory = ".local/share/magpie";
        mode = "0700";
      }
      # .cache/magpie 含 agents-state.json 與 sessions.json 等狀態,非可拋棄快取。
      {
        directory = ".cache/magpie";
        mode = "0700";
      }
      {
        directory = ".local/state/magpie";
        mode = "0700";
      }
    ];
  };
}
