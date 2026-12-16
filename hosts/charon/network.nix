{
  networking.nameservers = [
    # 停用 resolved 時直寫 resolv.conf,glibc 上限 MAXNS = 3。
    "223.5.5.5"
    "223.6.6.6"
    "2400:3200::1"
  ];

  systemd.network.networks."10-eth0" = {
    matchConfig.Name = "eth0";
    address = [ "192.168.2.1/24" ];
    networkConfig = {
      DHCP = "ipv6";
      IPv6AcceptRA = true;
    };
    routes = [
      {
        Destination = "0.0.0.0/0";
        Gateway = "192.168.2.2";
      }
    ];
  };
}
