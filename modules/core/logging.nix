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

    # core dump 可能含金鑰:限制容量並於開機清空,僅保留本次開機紀錄。
    # 上游 tmpfiles 已以 d 建立目錄;以 glob 清除內容避免同名路徑重複告警。
    systemd.coredump.settings.Coredump.MaxUse = cfg.coredumpMaxUse;

    systemd.tmpfiles.rules = [
      "R! /var/lib/systemd/coredump/*"
    ];
  };
}
