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
      nssmdns4 = true;
      # mDNS 固定使用 5353/udp。
      openFirewall = true;

      # 廣播 <hostName>.local 位址;新 settings 預設 publish-addresses = false,少了會解析不到。
      settings.publish = {
        disable-publishing = false;
        disable-user-service-publishing = false;
        publish-addresses = true;
        publish-domain = true;
      };
    };
  };
}
