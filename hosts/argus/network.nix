{
  networking = {
    nameservers = [
      # 首选本机分流 DNS，保留公共上游供启动或重启窗口回退（glibc MAXNS = 3）。
      "127.0.0.1"
      "223.5.5.5"
      "119.29.29.29"
    ];
    resolvconf.extraOptions = [
      "timeout:1"
      "attempts:2"
    ];
  };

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
