{
  networking.nameservers = [
    # 停用 resolved 時直寫 resolv.conf,glibc 上限 MAXNS = 3。
    "223.5.5.5"
    "119.29.29.29"
    "2400:3200::1"
  ];

  systemd.network.networks."10-eth0" = {
    matchConfig.Type = "ether";
    address = [ "10.10.10.9/24" ];
    networkConfig = {
      DHCP = "ipv6";
      IPv6AcceptRA = true;
    };
    routes = [
      {
        Destination = "0.0.0.0/0";
        Gateway = "10.10.10.1";
      }
    ];
  };
}
