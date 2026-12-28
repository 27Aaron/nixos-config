{ hostName, lib, ... }:
{
  boot = {
    kernelModules = [ "tcp_bbr" ];
    kernel.sysctl = {
      "net.core.default_qdisc" = lib.mkDefault "fq";
      "net.ipv4.tcp_congestion_control" = lib.mkDefault "bbr";
    };
  };

  networking = {
    inherit hostName;
    nftables.enable = true;
  };
}
