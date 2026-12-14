{ lib, vars, ... }:
{
  time.timeZone = lib.mkDefault vars.timeZone;

  i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";
}
