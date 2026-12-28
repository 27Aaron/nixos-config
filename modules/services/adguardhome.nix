{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.adguardhome;
in
{
  options.services'.adguardhome = {
    enable = lib.mkEnableOption "AdGuard Home as the LAN-facing DNS server, forwarding to mosdns";

    webPort = lib.mkOption {
      type = lib.types.port;
      default = 3000;
      description = ''
        Web UI port. Passed via `--web-addr` (`[::]:<port>` when IPv6 is
        enabled, `0.0.0.0:<port>` otherwise; overrides the config file) and
        opened in the firewall. Select all interfaces and this port in the
        first-run wizard.
      '';
    };

    lanInterface = lib.mkOption {
      type = lib.types.nonEmptyStr;
      default = "eth0";
      description = "LAN interface on which DNS and the web UI are opened.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.services.resolved.enable;
        message = "services'.adguardhome listens on port 53 and conflicts with systemd-resolved.";
      }
      {
        assertion = cfg.webPort != 53;
        message = "services'.adguardhome.webPort cannot be 53 (reserved for DNS).";
      }
      {
        assertion = config.services'.mosdns.enable -> config.services'.mosdns.port == 5335;
        message = "AdGuard Home's wizard upstream is 127.0.0.1:5335; keep services'.mosdns.port at 5335 or update the stored upstream.";
      }
    ];

    # settings 须保持 null，否则生成配置会跳过首次向导并以空账号无认证启动。
    # DynamicUser 状态在 /var/lib/private/AdGuardHome（已持久化），重复 bind mount 会报 EXDEV。
    # 首次向导：网页与 DNS 均选所有接口（兼顾 127.0.0.1 本机解析，对外由 nftables 限制源网段），bootstrap 用 223.5.5.5，过滤器用 https://anti-AD.net/easylist.txt。
    services.adguardhome = {
      enable = true;
      extraArgs = [
        "--web-addr"
        "${if config.networking.enableIPv6 then "[::]" else "0.0.0.0"}:${toString cfg.webPort}"
      ];
    };

    systemd.services.adguardhome = {
      after = lib.optional config.services'.mosdns.enable "mosdns.service";
      wants = lib.optional config.services'.mosdns.enable "mosdns.service";
      # 重载过滤规则时新旧规则树并存，默认 GOGC=100 会放任堆翻倍至 700+ MiB 挤占小内存主机。
      environment.GOMEMLIMIT = lib.mkDefault "384MiB";
      # 上游未设 StateDirectoryMode（默认 0755），会触发 AdGuard Home 启动 permcheck 告警。
      serviceConfig.StateDirectoryMode = "0700";
    };

    networking.firewall = {
      interfaces.${cfg.lanInterface}.allowedTCPPorts = [ cfg.webPort ];
      # 双栈接口常带公网 IPv6；53 仅放行私网与本地链路源地址，防止上游漏拦时暴露开放解析器。
      extraInputRules = ''
        iifname "${cfg.lanInterface}" ip saddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 } meta l4proto { tcp, udp } th dport 53 accept
      ''
      + lib.optionalString config.networking.enableIPv6 ''
        iifname "${cfg.lanInterface}" ip6 saddr { fc00::/7, fe80::/10 } meta l4proto { tcp, udp } th dport 53 accept
      '';
    };
  };
}
