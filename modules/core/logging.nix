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
    # nixpkgs 停用 create-log-dirs,不建立 /var/log/journal,預設 auto 模式因此退回 /run 的暫存日誌;
    # 設為 persistent 由 journald 自行建立目錄。容量上限原本為檔案系統 10%,
    # /var/log 位於持久卷會高達數十 GB。
    services.journald.settings.Journal = {
      Storage = "persistent";
      SystemMaxUse = cfg.journalMaxUse;
      RuntimeMaxUse = cfg.journalRuntimeMaxUse;
    };

    # core dump 可能含金鑰:獨立掛載 tmpfs 避免寫進 @persistent 被 btrbk 快照保留 14 天,
    # 重開機亦會連同 .#core* 暫存檔徹底清空。
    systemd.coredump.settings.Coredump.MaxUse = cfg.coredumpMaxUse;

    systemd.mounts = [
      {
        description = "Volatile core dump storage";
        what = "tmpfs";
        where = "/var/lib/systemd/coredump";
        type = "tmpfs";
        options = "mode=0755,nosuid,nodev,noexec,size=${cfg.coredumpMaxUse}";
        # 停用預設依賴(會隱含 Before=local-fs.target),改排在 tmpfiles 與 preservation 之後、
        # sysinit.target 之前,確保掛載點已就緒且不產生排序環。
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
