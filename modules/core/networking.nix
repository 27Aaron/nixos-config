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
    # 默认 nixos.pool.ntp.org 在 TUN 或透明网关下会绕行海外代理，改用命中直连规则的国内源。
    timeServers = lib.mkDefault [
      "ntp.aliyun.com"
      "ntp.tencent.com"
      "ntp.ntsc.ac.cn"
    ];
  };
}
