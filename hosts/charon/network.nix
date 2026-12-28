{
  networking.nameservers = [
    # 禁用 resolved 时直写 resolv.conf，glibc 上限 MAXNS = 3。
    "223.5.5.5"
    "119.29.29.29"
    "2400:3200::1"
  ];

  systemd.network.networks."10-eth0" = {
    matchConfig.Type = "ether";
    address = [ "192.168.2.1/24" ];
    networkConfig = {
      DHCP = "ipv6";
      IPv6AcceptRA = true;
    };
    # 开启 IPv6 转发后 DHCPv6 默认请求 IA_PD，会白占上游前缀池并在 lo 生成黑洞路由。
    dhcpV6Config.UseDelegatedPrefix = false;
    routes = [
      {
        Destination = "0.0.0.0/0";
        Gateway = "192.168.2.2";
      }
    ];
  };
}
