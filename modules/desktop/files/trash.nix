{
  config,
  lib,
  lib',
  pkgs,
  ...
}:
let
  cfg = config.desktop'.trash;
  inherit (config.user') home;
  hardening = lib'.systemdHardening;
in
{
  options.desktop'.trash = {
    enable = lib.mkEnableOption "periodic purge of old trash items and rm-to-trash alias";

    retentionDays = lib.mkOption {
      type = lib.types.ints.positive;
      default = 30;
      description = "Delete trash items older than this many days.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.trash-cli ];

    # 仅在交互式 shell 将 rm 导向回收站，不影响脚本；永久删除用 command rm。
    hm'.home.shellAliases.rm = "trash-put";

    # 家目录回收站在 tmpfs 上随重启清空，但持久目录的 .Trash-$uid 会持续累积且文件管理器不显示，须定期清理。
    systemd.services.trash-empty = {
      description = "Purge trash items older than ${toString cfg.retentionDays} days";

      # .Trash-$uid 位于 preservation bind mount 内（不排在 local-fs.target 后），需同时等待两者。
      after = [
        "local-fs.target"
      ]
      ++ lib.optional config.hardware'.persistence.enable "preservation.target";

      serviceConfig = hardening.mkDefaults hardening.service // {
        Type = "oneshot";
        User = config.user'.name;
        ExecStart = "${lib.getExe' pkgs.trash-cli "trash-empty"} ${toString cfg.retentionDays} -f";
        Environment = [
          "HOME=${home}"
          "XDG_DATA_HOME=${home}/.local/share"
        ];

        # trash-cli 会扫描各挂载点的 .Trash-$uid，需要 /proc/mounts 与用户数据（含持久卷）写权限。
        PrivateNetwork = true;
        ProtectHome = false;
        ProcSubset = "all";
        ReadWritePaths = [
          home
        ]
        ++ lib.optional config.hardware'.persistence.enable "/persistent";
        RemoveIPC = false;
        RestrictAddressFamilies = [ "AF_UNIX" ];
      };
    };

    systemd.timers.trash-empty = {
      description = "Timer for the trash retention purge";
      wantedBy = [ "timers.target" ];

      timerConfig = {
        OnCalendar = "daily";
        # 分散触发时间，避免集中唤醒磁盘。
        RandomizedDelaySec = "15min";
        Persistent = true;
      };
    };
  };
}
