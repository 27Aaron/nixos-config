{ config, lib, ... }:
let
  magpieWeb = config.services'.magpie.web;
in
{
  networking = {
    enableIPv6 = false;
    nameservers = [ "10.10.10.1" ];

    # output 鏈以 dnat 保留目的位址:redirect 會改寫為 127.0.0.1,而 magpie 僅綁定區網位址。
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
    matchConfig.Type = "ether";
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
