{ config, lib, ... }:
let
  magpieWeb = config.services'.magpie.web;
in
{
  networking = {
    enableIPv6 = false;
    nameservers = [ "10.10.10.1" ];

    # magpie 以非特權埠提供 UI;80 在 prerouting 以 redirect、output 以 dnat 轉入(output 的 redirect
    # 會將目的 IP 改寫為 127.0.0.1,而 magpie 僅綁定區網位址),避免調降全系統特權埠門檻。
    nftables.tables.magpie-web = lib.mkIf magpieWeb.enable {
      family = "inet";
      content = ''
        chain prerouting {
          type nat hook prerouting priority dstnat; policy accept;
          ip daddr ${magpieWeb.bind} tcp dport 80 redirect to :${toString magpieWeb.port}
        }

        chain output {
          type nat hook output priority dstnat; policy accept;
          ip daddr ${magpieWeb.bind} tcp dport 80 dnat to ${magpieWeb.bind}:${toString magpieWeb.port}
        }
      '';
    };
  };

  systemd.network.networks."10-eth0" = {
    matchConfig.Name = "eth0";
    address = [ "10.10.10.254/24" ];
    networkConfig = {
      IPv6AcceptRA = false;
      LinkLocalAddressing = "no";
    };
    routes = [
      {
        Destination = "0.0.0.0/0";
        Gateway = "10.10.10.1";
      }
    ];
  };
}
