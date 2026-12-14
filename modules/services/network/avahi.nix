{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.avahi;
in
{
  options.services'.avahi = {
    enable = lib.mkEnableOption "Avahi mDNS, publishing this host as <hostName>.local on the LAN";
  };

  config = lib.mkIf cfg.enable {
    services.avahi = {
      enable = true;
      # IPv6 主機同時發布 AAAA,兩種 mDNS 解析都開。
      nssmdns4 = true;
      nssmdns6 = true;

      # publish-addresses 預設為 false,少了會解析不到;disable-user-service-publishing 阻止使用者廣播服務。
      settings.publish = {
        disable-publishing = false;
        disable-user-service-publishing = true;
        publish-addresses = true;
        publish-domain = true;
      };
    };
  };
}
