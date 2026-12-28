{ config, lib, ... }:
{
  config = lib.mkIf config.services.logrotate.enable {
    # 用临时文件加 rename() 更新状态，单文件 bind mount 会报 EBUSY，改为持久化上层目录。
    preservation'.os.directories = [
      {
        directory = "/var/lib/logrotate";
        mode = "0755";
      }
    ];

    services.logrotate.extraArgs = [
      "--state"
      "/var/lib/logrotate/status"
    ];

    # 启用持久化时由 preservation 创建，禁用时由此补建以免重复规则。
    systemd.tmpfiles.rules = lib.optional (
      !config.hardware'.persistence.enable
    ) "d /var/lib/logrotate 0755 root root -";
  };
}
