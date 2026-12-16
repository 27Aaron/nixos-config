{ config, ... }:
{
  networking = {
    enableIPv6 = false;
    nameservers = [ "10.10.10.1" ];

    # magpie 以非特權埠提供 UI;80 在 prerouting/output 轉入,避免調降全系統特權埠門檻。
    nftables.tables.magpie-web = {
      family = "inet";
      content = ''
        chain prerouting {
          type nat hook prerouting priority dstnat; policy accept;
          ip daddr 10.10.10.254 tcp dport 80 redirect to :${toString config.services'.magpie.web.port}
        }

        chain output {
          type nat hook output priority dstnat; policy accept;
          ip daddr 10.10.10.254 tcp dport 80 redirect to :${toString config.services'.magpie.web.port}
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
