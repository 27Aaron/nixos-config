{
  config,
  lib,
  ...
}:
let
  cfg = config.core'.logging;
in
{
  options.core'.logging = {
    journalMaxUse = lib.mkOption {
      type = lib.types.str;
      default = "2G";
      description = "Persistent journal size cap.";
    };

    journalRuntimeMaxUse = lib.mkOption {
      type = lib.types.str;
      default = "256M";
      description = "Volatile journal size cap, counted against RAM because /run is tmpfs.";
    };

    coredumpMaxUse = lib.mkOption {
      type = lib.types.str;
      default = "1G";
      description = "Core dump size cap.";
    };
  };

  config = {
    services.journald.settings.Journal = {
      # nixpkgs 禁用了 create-log-dirs，默认 auto 会退回 /run 临时日志；设 persistent 由 journald 自建目录。
      Storage = "persistent";
      SystemMaxUse = cfg.journalMaxUse;
      RuntimeMaxUse = cfg.journalRuntimeMaxUse;
    };

    systemd.coredump.settings.Coredump.MaxUse = cfg.coredumpMaxUse;

    # /var/lib/systemd 在持久卷上；独立挂载 tmpfs 避免可能含密钥的 core dump 落盘。
    systemd.mounts = lib.mkIf config.systemd.coredump.enable [
      {
        description = "Volatile core dump storage";
        what = "tmpfs";
        where = "/var/lib/systemd/coredump";
        type = "tmpfs";
        options = "mode=0755,nosuid,nodev,noexec,size=${cfg.coredumpMaxUse}";
        # 默认依赖隐含 Before=local-fs.target，会与 tmpfiles、preservation 形成排序环。
        unitConfig.DefaultDependencies = false;
        after = [
          "systemd-tmpfiles-setup.service"
        ]
        ++ lib.optional config.hardware'.persistence.enable "preservation.target";
        conflicts = [ "umount.target" ];
        before = [
          "sysinit.target"
          "umount.target"
        ];
        wantedBy = [ "sysinit.target" ];
      }
    ];
  };
}
