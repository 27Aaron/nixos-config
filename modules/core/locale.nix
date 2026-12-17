{ lib, vars, ... }:
{
  time.timeZone = lib.mkDefault vars.timeZone;

  # 設於系統層級,使 shell 與 systemd --user 排序一致。
  i18n.extraLocaleSettings.LC_COLLATE = lib.mkDefault "C.UTF-8";
}
