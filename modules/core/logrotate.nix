{ config, lib, ... }:
{
  config = lib.mkIf config.services.logrotate.enable {
    # 以暫存檔加 rename() 更新狀態檔,單檔 bind mount 會報 EBUSY,改持久化上層目錄。
    preservation'.os.directories = [
      "/var/lib/logrotate"
    ];

    services.logrotate.extraArgs = [
      "--state"
      "/var/lib/logrotate/status"
    ];

    # 啟用持久化時由 preservation 建立,停用時由此補建以避免重複規則。
    systemd.tmpfiles.rules = lib.optional (
      !config.hardware'.persistence.enable
    ) "d /var/lib/logrotate 0755 root root -";
  };
}
