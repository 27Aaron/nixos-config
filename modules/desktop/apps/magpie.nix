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

    # 托盘程序兼任本地网关，关闭窗口后仍须后台常驻。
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
      ".config/magpie"
      ".local/share/magpie"
      # 含 agents-state.json 与 sessions.json 等运行状态，非可丢弃缓存。
      ".cache/magpie"
      ".local/state/magpie"
    ];
  };
}
