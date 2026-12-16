{ config, lib, ... }:
{
  config = lib.mkIf config.services.logrotate.enable {
    # 狀態檔不持久化會於每次開機重跑輪替;因以暫存檔加 rename() 更新,單檔 bind mount 會報 EBUSY,改持久化上層目錄。
    preservation'.os.directories = [
      "/var/lib/logrotate"
    ];

    services.logrotate.extraArgs = [
      "--state"
      "/var/lib/logrotate/status"
    ];

    # 沒有持久化時仍須存在,否則 logrotate 無法寫入狀態檔;有持久化時由 preservation 建立。
    systemd.tmpfiles.rules = lib.optional (!config.hardware'.persistence.enable) (
      "d /var/lib/logrotate 0755 root root -"
    );
  };
}
