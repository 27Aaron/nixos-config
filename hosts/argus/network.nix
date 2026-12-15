{
  networking.nameservers = [
    "223.5.5.5"
    "119.29.29.29"
    "2400:3200::1"
    "2400:3200:baba::1"
  ];

  systemd.network.networks."10-eth0" = {
    matchConfig.Name = "eth0";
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
