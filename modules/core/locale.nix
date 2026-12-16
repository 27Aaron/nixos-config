{ lib, vars, ... }:
{
  time.timeZone = lib.mkDefault vars.timeZone;

  i18n = {
    defaultLocale = lib.mkDefault "en_US.UTF-8";
    # 設於系統層級,使 shell、systemd --user 與圖形程式(如檔案總管排序)一致。
    extraLocaleSettings.LC_COLLATE = lib.mkDefault "C.UTF-8";
  };
}
