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
      # 僅在啟用 IPv6 的主機解析 AAAA,避免停用 IPv6 時仍啟用 nss-mdns6。
      nssmdns4 = true;
      nssmdns6 = config.networking.enableIPv6;

      # publish-addresses 預設為 false,少了會解析不到;disable-user-service-publishing 由上游預設為 true 並受安全測試把關。
      settings.publish = {
        disable-publishing = false;
        publish-addresses = true;
        publish-domain = true;
      };
    };
  };
}
