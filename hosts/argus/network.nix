{
  # mosdns 与 AdGuard Home 均自带独立 bootstrap，本机解析直接走本机分流服务。
  networking.nameservers = [ "127.0.0.1" ];

  systemd.network.networks."10-eth0" = {
    matchConfig.Type = "ether";
    address = [ "10.10.10.9/24" ];
    # IPv6AcceptRA 默认已按 RA 的 M/O 标志按需拉起 DHCPv6，无需设 DHCP = "ipv6" 空跑轮询。
    networkConfig.IPv6AcceptRA = true;
    routes = [
      {
        Destination = "0.0.0.0/0";
        Gateway = "10.10.10.1";
      }
    ];
  };
}
