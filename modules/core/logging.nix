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
      # nixpkgs 停用 create-log-dirs,預設 auto 會退回 /run 暫存日誌;設 persistent 由 journald 自建目錄。
      Storage = "persistent";
      SystemMaxUse = cfg.journalMaxUse;
      RuntimeMaxUse = cfg.journalRuntimeMaxUse;
    };

    systemd.coredump.settings.Coredump.MaxUse = cfg.coredumpMaxUse;

    # /var/lib/systemd 位於持久卷;獨立掛載 tmpfs 避免可能含金鑰的 core dump 寫入磁碟。
    systemd.mounts = lib.mkIf config.systemd.coredump.enable [
      {
        description = "Volatile core dump storage";
        what = "tmpfs";
        where = "/var/lib/systemd/coredump";
        type = "tmpfs";
        options = "mode=0755,nosuid,nodev,noexec,size=${cfg.coredumpMaxUse}";
        # 預設依賴隱含 Before=local-fs.target,會與 tmpfiles、preservation 形成排序環。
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
