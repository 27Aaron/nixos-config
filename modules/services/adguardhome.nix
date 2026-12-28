{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services'.adguardhome;

  filters = [
    {
      id = 1;
      enabled = true;
      name = "Sukka's AdGuardHome Blocklist";
      url = "https://ruleset.skk.moe/Internal/reject-adguardhome.txt";
    }
    {
      id = 2;
      enabled = true;
      name = "HaGeZi's Pro Blocklist";
      url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_48.txt";
    }
    {
      id = 3;
      enabled = true;
      name = "1Hosts (Lite)";
      url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_24.txt";
    }
    {
      id = 4;
      enabled = true;
      name = "CHN: anti-AD";
      url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_21.txt";
    }
    {
      id = 5;
      enabled = true;
      name = "HaGeZi's Apple Tracker Blocklist";
      url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_67.txt";
    }
  ];
in
{
  options.services'.adguardhome = {
    enable = lib.mkEnableOption "AdGuard Home as the LAN-facing DNS server, forwarding to mosdns";

    webPort = lib.mkOption {
      type = lib.types.port;
      default = 3000;
      description = "Web UI port opened to private LAN sources on `lanInterface`.";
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
    ];

    # DynamicUser 状态在 /var/lib/private/AdGuardHome（已持久化），重复 bind mount 会报 EXDEV。
    services.adguardhome = {
      enable = true;
      mutableSettings = false;
      settings = {
        http.address = "${
          if config.networking.enableIPv6 then "[::]" else "0.0.0.0"
        }:${toString cfg.webPort}";
        users = [ ];
        language = "zh-cn";
        theme = "dark";

        dns = {
          bind_hosts = [ "0.0.0.0" ];
          port = 53;
          upstream_dns =
            if config.services'.mosdns.enable then
              [ "127.0.0.1:${toString config.services'.mosdns.port}" ]
            else
              [
                "223.5.5.5"
                "119.29.29.29"
              ];
          bootstrap_dns = [
            "223.5.5.5"
            "119.29.29.29"
          ];
          # 默认按 /24 限速 20 QPS，同网段多设备并发打开网页时会丢包触发重传。
          ratelimit = 0;
          use_private_ptr_resolvers = false;
        };

        filtering = {
          protection_enabled = true;
          filtering_enabled = true;
          filters_update_interval = 24;
        };

        inherit filters;

        # 补上随 AdAway 移除的唯二命中域名；B 站 P2P 与 sentry.io 已分别由 Sukka 和 anti-AD 覆盖。
        user_rules = [ "||split.io^" ];

        querylog = {
          enabled = true;
          file_enabled = true;
          interval = "1d";
          size_memory = 2000;
        };

        statistics = {
          enabled = true;
          interval = "1d";
        };

        log.enabled = true;
      };
    };

    systemd.services.adguardhome = {
      after = lib.optional config.services'.mosdns.enable "mosdns.service";
      wants = lib.optional config.services'.mosdns.enable "mosdns.service";
      # 重载过滤规则时新旧规则树并存，默认 GOGC=100 会放任堆翻倍至 700+ MiB 挤占小内存主机。
      environment.GOMEMLIMIT = lib.mkDefault "384MiB";
      # 清理已从声明式 filters 移除的旧规则缓存文件。
      preStart = lib.mkAfter ''
        if [ -d "$STATE_DIRECTORY/data/filters" ]; then
          ${lib.getExe pkgs.findutils} "$STATE_DIRECTORY/data/filters" -maxdepth 1 -type f \
            ${lib.concatMapStringsSep " " (f: "! -name '${toString f.id}.txt'") filters} \
            -delete
        fi
      '';
      # 上游未设 StateDirectoryMode（默认 0755），会触发 AdGuard Home 启动 permcheck 告警。
      serviceConfig.StateDirectoryMode = "0700";
    };

    networking.firewall.extraInputRules =
      let
        v4 = "{ 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 }";
        v6 = "{ fc00::/7, fe80::/10 }";
      in
      # 双栈接口常带公网 IPv6；DNS 与免认证网页端均仅放行私网与本地链路源地址。
      ''
        iifname "${cfg.lanInterface}" ip saddr ${v4} tcp dport { 53, ${toString cfg.webPort} } accept
        iifname "${cfg.lanInterface}" ip saddr ${v4} udp dport 53 accept
      ''
      + lib.optionalString config.networking.enableIPv6 ''
        iifname "${cfg.lanInterface}" ip6 saddr ${v6} tcp dport { 53, ${toString cfg.webPort} } accept
        iifname "${cfg.lanInterface}" ip6 saddr ${v6} udp dport 53 accept
      '';
  };
}
