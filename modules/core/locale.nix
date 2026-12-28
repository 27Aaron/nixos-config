{ lib, vars, ... }:
{
  time.timeZone = lib.mkDefault vars.timeZone;

  # 设在系统层，确保 shell 与 systemd --user 排序一致。
  i18n.extraLocaleSettings.LC_COLLATE = lib.mkDefault "C.UTF-8";
}
