{
  networking.nameservers = [
    "223.5.5.5"
    "223.6.6.6"
    "2400:3200::1"
    "2400:3200:baba::1"
  ];

  systemd.network.networks."10-eth0" = {
    matchConfig.Name = "eth0";
    address = [ "192.168.2.1/24" ];
    gateway = [ "192.168.2.2" ];
    networkConfig = {
      DHCP = "ipv6";
      IPv6AcceptRA = true;
    };
  };
}
