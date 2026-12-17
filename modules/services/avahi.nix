{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.avahi;
in
{
  options.services'.avahi.enable = lib.mkEnableOption "Avahi mDNS, publishing this host as <hostName>.local on the LAN";

  config = lib.mkIf cfg.enable {
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      nssmdns6 = config.networking.enableIPv6;

      settings.publish = {
        disable-publishing = false;
        publish-addresses = true;
        publish-domain = true;
      };
    };

    # 避免早於 resolvconf 啟動時找不到 /etc/resolv.conf 並多觸發一次 SIGHUP。
    systemd.services.avahi-daemon.after = [ "resolvconf.service" ];
  };
}
