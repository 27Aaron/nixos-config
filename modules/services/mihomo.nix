{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services'.mihomo;
  secretFile = "${inputs.secrets}/services/mihomo.yaml";

  testUrl = "https://cp.cloudflare.com/generate_204";
  metaRules = "https://fastly.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@meta/geo";
  customRules = "https://fastly.jsdelivr.net/gh/27Aaron/ProxyRules@custom/Rules";
  iconBase = "https://github.com/Koolson/Qure/raw/master/IconSet/Color";

  # mrs 规则集必填 behavior（geosite 用 domain，geoip 用 ipcidr），否则启动失败。
  mrsProvider = name: behavior: url: {
    inherit name behavior url;
    type = "http";
    format = "mrs";
    interval = 86400;
    path = "./ruleset/${name}.mrs";
  };

  chinaNameservers = [
    "223.5.5.5"
    "119.29.29.29"
  ];

  chinaDNS = [
    "https://dns.alidns.com/dns-query#DIRECT"
    "https://doh.pub/dns-query#DIRECT"
  ];

  foreignDNS = [
    "https://dns.cloudflare.com/dns-query#Proxies"
    "https://dns.google/dns-query#Proxies"
  ];

  tunExcludes = [
    "10.0.0.0/8"
    "100.64.0.0/10"
    "127.0.0.0/8"
    "169.254.0.0/16"
    "172.16.0.0/12"
    "192.0.0.0/24"
    "192.0.2.0/24"
    "192.168.0.0/16"
    "198.51.100.0/24"
    "203.0.113.0/24"
    "224.0.0.0/4"
    "255.255.255.255/32"
    "::1/128"
    "fc00::/7"
    "fe80::/10"
    "ff00::/8"
    "::ffff:0:0:0/96"
  ];

  regionGroup = region: icon: filter: {
    name = region;
    inherit filter;
    type = "url-test";
    url = testUrl;
    interval = 300;
    timeout = 3000;
    tolerance = 20;
    lazy = true;
    max-failed-times = 3;
    expected-status = "204";
    empty-fallback = "REJECT";
    include-all = true;
    exclude-type = "DIRECT";
    icon = "${iconBase}/${icon}.png";
  };

  serviceGroup = name: icon: proxies: {
    inherit name proxies;
    type = "select";
    url = testUrl;
    icon = "${iconBase}/${icon}.png";
  };

  regionFallback = [
    "Manual"
    "HKG"
    "JPN"
    "SGP"
    "USA"
  ];

  aiFallback = [
    "Manual"
    "JPN"
    "SGP"
    "USA"
  ];

  # .mrs domain 规则集不支持 DOMAIN-KEYWORD，在此补齐自定义规则所需条目。
  aiRules = [
    "DOMAIN-KEYWORD,datadog,AI"
    "DOMAIN-SUFFIX,sentry-cdn.com,AI"
    "DOMAIN-SUFFIX,sift.com,AI"
    "DOMAIN-SUFFIX,siftscience.com,AI"
    "AND,((DOMAIN-KEYWORD,siri),(DOMAIN-SUFFIX,apple.com)),AI"
    "RULE-SET,Anthropic,AI"
    "RULE-SET,Anthropic_ip,AI,no-resolve"
    "RULE-SET,AppleAI,AI"
    "RULE-SET,AI,AI"
  ];

  serviceRules = [
    "RULE-SET,ApplePush,Proxies"
    "RULE-SET,ApplePush_ip,Proxies,no-resolve"
    "RULE-SET,google,Google"
    "RULE-SET,google_ip,Google,no-resolve"
    "RULE-SET,telegram,Telegram"
    "RULE-SET,telegram_ip,Telegram,no-resolve"
    "RULE-SET,twitter,Twitter"
    "RULE-SET,twitter_ip,Twitter,no-resolve"
    "RULE-SET,steam_cn,DIRECT"
    "RULE-SET,steam,Steam"
  ];

  ruleProviders = {
    AI = mrsProvider "AI" "domain" "${metaRules}/geosite/category-ai-!cn.mrs";
    Anthropic = mrsProvider "anthropic" "domain" "${customRules}/Anthropic/Anthropic.mrs";
    Anthropic_ip = mrsProvider "anthropic_ip" "ipcidr" "${customRules}/Anthropic/Anthropic.ipcidr.mrs";
    AppleAI = mrsProvider "appleai" "domain" "${customRules}/AppleAI/AppleAI.mrs";
    ApplePush = mrsProvider "applepush" "domain" "${customRules}/ApplePush/ApplePush.mrs";
    ApplePush_ip = mrsProvider "applepush_ip" "ipcidr" "${customRules}/ApplePush/ApplePush.ipcidr.mrs";
    cn = mrsProvider "cn" "domain" "${metaRules}/geosite/cn.mrs";
    cn_ip = mrsProvider "cn_ip" "ipcidr" "${metaRules}/geoip/cn.mrs";
    google = mrsProvider "google" "domain" "${metaRules}/geosite/google.mrs";
    google_ip = mrsProvider "google_ip" "ipcidr" "${metaRules}/geoip/google.mrs";
    telegram = mrsProvider "telegram" "domain" "${metaRules}/geosite/telegram.mrs";
    telegram_ip = mrsProvider "telegram_ip" "ipcidr" "${metaRules}/geoip/telegram.mrs";
    twitter = mrsProvider "twitter" "domain" "${metaRules}/geosite/twitter.mrs";
    twitter_ip = mrsProvider "twitter_ip" "ipcidr" "${metaRules}/geoip/twitter.mrs";
    steam = mrsProvider "steam" "domain" "${metaRules}/geosite/steam.mrs";
    steam_cn = mrsProvider "steam_cn" "domain" "${metaRules}/geosite/steam@cn.mrs";
    ads = mrsProvider "ads" "domain" "${metaRules}/geosite/category-ads-all.mrs";
    private = mrsProvider "private" "domain" "${metaRules}/geosite/private.mrs";
    private_ip = mrsProvider "private_ip" "ipcidr" "${metaRules}/geoip/private.mrs";
  };

  mihomoConfig = {
    mixed-port = cfg.port;
    allow-lan = cfg.allowLan;
    bind-address = if cfg.allowLan then "*" else "127.0.0.1";
    mode = "rule";
    log-level = cfg.logLevel;
    inherit (cfg) ipv6;
    unified-delay = true;
    tcp-concurrent = true;
    keep-alive-idle = 30;
    keep-alive-interval = 15;
    external-controller = "${
      if !cfg.allowLan then
        "127.0.0.1"
      else if cfg.ipv6 then
        "[::]"
      else
        "0.0.0.0"
    }:${toString cfg.controllerPort}";
    secret = config.sops.placeholder.mihomo-secret;
    profile = {
      store-selected = true;
      store-fake-ip = cfg.tun.enable;
    };

    tun = lib.optionalAttrs cfg.tun.enable {
      enable = true;
      stack = "system";
      auto-route = true;
      strict-route = true;
      auto-redirect = true;
      auto-detect-interface = true;
      dns-hijack = [
        "any:53"
        "tcp://any:53"
      ];
      route-exclude-address = tunExcludes;
    };

    sniffer = {
      enable = true;
      sniff = {
        HTTP = {
          ports = [
            "80"
            "8080-8880"
          ];
          override-destination = true;
        };
        TLS.ports = [
          "443"
          "8443"
        ];
        QUIC.ports = [
          "443"
          "8443"
        ];
      };
      skip-domain = [
        "Mijia Cloud"
        "+.push.apple.com"
        "captive.apple.com"
      ];
    };

    dns = {
      enable = true;
      inherit (cfg) ipv6;
      default-nameserver = chinaNameservers;
      proxy-server-nameserver = chinaDNS;
      nameserver = foreignDNS;
      nameserver-policy."rule-set:cn" = chinaDNS;
      direct-nameserver = chinaNameservers;
      use-system-hosts = true;
      cache-algorithm = "arc";
    }
    // lib.optionalAttrs cfg.tun.enable (
      {
        enhanced-mode = "fake-ip";
        fake-ip-range = "198.18.0.1/16";
        fake-ip-filter = [
          "rule-set:private"
          "rule-set:cn"
        ];
      }
      // lib.optionalAttrs cfg.ipv6 {
        # 默认 ULA 落在 tunExcludes 的 fc00::/7，改用 RFC 5180 网段避开排除列表。
        fake-ip-range6 = "2001:2::/48";
      }
    );

    proxy-providers.subscription = {
      type = "http";
      url = config.sops.placeholder.mihomo-subscription;
      interval = 3600;
      path = "./providers/subscription.yaml";
      health-check = {
        enable = true;
        url = testUrl;
        interval = 600;
        timeout = 3000;
        lazy = true;
      };
    };

    proxy-groups = [
      {
        name = "Manual";
        type = "select";
        include-all = true;
        icon = "https://raw.githubusercontent.com/shindgew/WHATSINStash/main/icon/fallback.png";
      }
      (serviceGroup "AI" "ChatGPT" aiFallback)
      (serviceGroup "Google" "Google_Search" regionFallback)
      (serviceGroup "Telegram" "Telegram" regionFallback)
      (serviceGroup "Twitter" "Twitter" regionFallback)
      (serviceGroup "Steam" "Steam" regionFallback)
      (serviceGroup "Proxies" "Proxy" regionFallback)

      (regionGroup "HKG" "Hong_Kong" "(?i)(🇭🇰|香港|Hong.?Kong|\\bHKG\\b|\\bHK\\b)")
      (regionGroup "JPN" "Japan" "(?i)(🇯🇵|日本|东京|東京|大阪|Japan|\\bJPN\\b|\\bJP\\b)")
      (regionGroup "SGP" "Singapore" "(?i)(🇸🇬|新加坡|狮城|Singapore|\\bSGP\\b|\\bSG\\b)")
      (regionGroup "USA" "United_States" "(?i)(🇺🇸|美国|美國|United.?States|America|\\bUSA\\b|\\bUS\\b)")
    ];

    # 统一使用按需加载的 .mrs 规则集，避免解包整份 GeoSite.dat 与 geoip.metadb 造成数百 MiB 堆尖峰。
    rule-providers = ruleProviders;

    # 顺序：私网直连须最先，避免内网被误拦；aiRules 排在广告拦截前，防止误杀 AI 依赖域名。
    rules = [
      "RULE-SET,private,DIRECT"
      "RULE-SET,private_ip,DIRECT,no-resolve"
      "AND,((NETWORK,UDP),(DST-PORT,443),(NOT,((OR,((RULE-SET,cn),(RULE-SET,cn_ip,no-resolve)))))),REJECT"
    ]
    ++ aiRules
    ++ [ "RULE-SET,ads,REJECT" ]
    ++ serviceRules
    ++ [
      "RULE-SET,cn,DIRECT"
      "RULE-SET,cn_ip,DIRECT,no-resolve"
      "MATCH,Proxies"
    ];
  };

  # 构建期用 yj 转为块级 YAML（无 IFD），并为 <SOPS:…> 加引号防冒号破坏语法。
  # secret 若含引号、反斜线或换行仍会破坏 YAML，sops 中应使用 URL 或 hex 等格式。
  mihomoConfigFile =
    pkgs.runCommand "mihomo.yaml"
      {
        nativeBuildInputs = [ pkgs.yj ];
        passAsFile = [ "json" ];
        json = builtins.toJSON mihomoConfig;
      }
      ''
        yj -jy < "$jsonPath" \
          | sed -e 's/<SOPS:\([0-9a-f]\{64\}\):PLACEHOLDER>/"<SOPS:\1:PLACEHOLDER>"/g' \
          > "$out"
      '';

  lanPorts = [
    cfg.port
    cfg.controllerPort
  ];
in
{
  options.services'.mihomo = {
    enable = lib.mkEnableOption "mihomo proxy with the zashboard web UI";

    port = lib.mkOption {
      type = lib.types.port;
      default = 7890;
      description = "Mixed (HTTP/SOCKS) proxy port.";
    };

    controllerPort = lib.mkOption {
      type = lib.types.port;
      default = 9090;
      description = "external-controller port; zashboard is served on the same port under /ui.";
    };

    allowLan = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Listen on all interfaces and open the proxy and dashboard ports to private LAN sources.";
    };

    logLevel = lib.mkOption {
      type = lib.types.enum [
        "silent"
        "error"
        "warning"
        "info"
        "debug"
      ];
      default = "warning";
      description = "Log verbosity written to journald; live connections remain visible in zashboard.";
    };

    lanInterface = lib.mkOption {
      type = lib.types.nullOr lib.types.nonEmptyStr;
      default = null;
      example = "eth0";
      description = "Interface to scope `allowLan` firewall ports and `gateway` DNAT/forward rules to. Null opens ports on all interfaces.";
    };

    tun.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Route this host's traffic and DNS through TUN and fake-ip. Disable for a mixed-port proxy that leaves host traffic untouched.";
    };

    ipv6 = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Resolve AAAA and connect over IPv6. Enable only with working host IPv6.";
    };

    gateway = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Act as a LAN gateway: enables IP forwarding (`ipv6` also enables IPv6
        forwarding), accepts redirected TCP in the firewall, and enables
        `filterForward` scoped to `lanInterface`. Requires `tun.enable`. Note:
        IPv6 forwarding makes systemd-networkd ignore RAs unless `IPv6AcceptRA`
        is set on the interface.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.port != cfg.controllerPort;
        message = "services'.mihomo.port and controllerPort must differ.";
      }
      {
        assertion = cfg.gateway -> cfg.tun.enable;
        message = "services'.mihomo.gateway requires tun.enable.";
      }
      {
        assertion = cfg.ipv6 -> config.networking.enableIPv6;
        message = "services'.mihomo.ipv6 requires networking.enableIPv6.";
      }
    ];

    sops.secrets = {
      mihomo-subscription = {
        sopsFile = secretFile;
        key = "subscription";
      };
      mihomo-secret = {
        sopsFile = secretFile;
        key = "secret";
      };
    };

    sops.templates."mihomo.yaml" = {
      file = mihomoConfigFile;
      restartUnits = [ "mihomo.service" ];
    };

    # 上游以 DynamicUser 将状态存于 /var/lib/private/mihomo（已持久化），不另登记 preservation。
    services.mihomo = {
      enable = true;
      configFile = config.sops.templates."mihomo.yaml".path;
      tunMode = cfg.tun.enable;
      webui = pkgs.zashboard;
    };

    systemd.services.mihomo = {
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = 5;
      };
      # 限制订阅与规则热更新时的 Go 堆膨胀，避免在小内存网关上触发大量 swap。
      environment = {
        GOMEMLIMIT = lib.mkDefault "384MiB";
      }
      // lib.optionalAttrs cfg.ipv6 {
        # 启动时接口若尚无全局 IPv6 会停用 IPv6 TUN，见 WA-025。
        SKIP_SYSTEM_IPV6_CHECK = "true";
      };
      # 清理停用的整包 GeoX 数据库与已从 ruleProviders 移除的旧 .mrs 缓存。
      preStart = lib.mkAfter ''
        rm -f "$STATE_DIRECTORY/GeoIP.dat" "$STATE_DIRECTORY/GeoSite.dat" "$STATE_DIRECTORY/geoip.metadb"
        if [ -d "$STATE_DIRECTORY/ruleset" ]; then
          ${lib.getExe pkgs.findutils} "$STATE_DIRECTORY/ruleset" -maxdepth 1 -type f \
            ${lib.concatMapStringsSep " " (p: "! -name '${p.name}.mrs'") (lib.attrValues ruleProviders)} \
            -delete
        fi
      '';
    };

    # networkd 重配接口时默认清空外部 ip rule 与路由，会导致 TUN 的 2022 路由表悬空、UDP 代理静默失效。
    systemd.network.config.networkConfig = lib.mkIf (cfg.tun.enable && config.networking.useNetworkd) {
      ManageForeignRoutingPolicyRules = lib.mkDefault false;
      ManageForeignRoutes = lib.mkDefault false;
    };

    networking.firewall =
      let
        iif = lib.optionalString (cfg.lanInterface != null) ''iifname "${cfg.lanInterface}" '';
        ports = "{ ${lib.concatMapStringsSep ", " toString lanPorts} }";
        v4 = "{ 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 }";
        v6 = "{ fc00::/7, fe80::/10 }";
      in
      lib.mkMerge [
        # 双栈接口常带公网 IPv6；免认证混合代理与控制端口仅放行私网与本地链路源地址。
        (lib.mkIf cfg.allowLan {
          extraInputRules = ''
            ${iif}ip saddr ${v4} tcp dport ${ports} accept
          ''
          + lib.optionalString config.networking.enableIPv6 ''
            ${iif}ip6 saddr ${v6} tcp dport ${ports} accept
          '';
        })
        # auto-redirect 在 PREROUTING 把局域网 TCP 转到本机临时端口，须在 INPUT 放行 DNAT 流量；
        # 透明网关可能承接上游跨网段路由的动态公网 IPv6 子网，故仅按入站接口约束而不写死前缀。
        (lib.mkIf cfg.gateway {
          filterForward = true;
          extraInputRules = ''
            ${iif}meta l4proto tcp ct status dnat accept
          '';
          extraForwardRules = ''
            ${iif}accept
          '';
        })
      ];

    boot = lib.mkIf cfg.gateway {
      kernelModules = [ "nf_conntrack" ];
      # UDP/DNS 转发进 TUN 需 ip_forward；服务受 ProtectKernelTunables 限制无法自设。
      # 1 GB 主机默认 nf_conntrack_max 仅 7680 且已建立 TCP 保活 5 天，全网透明代理易积累残留连接打满表项。
      kernel.sysctl = {
        "net.ipv4.ip_forward" = 1;
        "net.netfilter.nf_conntrack_max" = lib.mkDefault 65536;
        "net.netfilter.nf_conntrack_tcp_timeout_established" = lib.mkDefault 7440;
      }
      // lib.optionalAttrs cfg.ipv6 {
        "net.ipv6.conf.all.forwarding" = 1;
      };
    };
  };
}
