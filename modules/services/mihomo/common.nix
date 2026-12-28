{ lib, pkgs }:
let
  metaRules = "https://fastly.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@meta/geo";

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
in
{
  inherit mrsProvider metaRules;

  # 构建期用 yj 转为块级 YAML（无 IFD）；quoteSops 为 <SOPS:…> 加引号，防冒号破坏语法。
  # secret 若含引号、反斜线或换行仍会破坏 YAML，sops 中应使用 URL 或 hex 等格式。
  toBlockYaml =
    {
      name,
      data,
      header ? "",
      quoteSops ? false,
    }:
    pkgs.runCommand name
      {
        nativeBuildInputs = [ pkgs.yj ];
        passAsFile = [
          "json"
          "header"
        ];
        json = builtins.toJSON data;
        inherit header;
      }
      ''
        {
          if [ -s "$headerPath" ]; then
            cat "$headerPath"
          fi
          yj -jy < "$jsonPath"${lib.optionalString quoteSops ''
            \
              | sed -e 's/<SOPS:\([0-9a-f]\{64\}\):PLACEHOLDER>/"<SOPS:\1:PLACEHOLDER>"/g' ''}
        } > "$out"
      '';

  testUrl = "http://cp.cloudflare.com/generate_204";

  rejectRuleProviders = {
    ads = mrsProvider "ads" "domain" "${metaRules}/geosite/category-ads-all.mrs";
  };
  adRejectRules = [
    "RULE-SET,ads,REJECT"
  ];
  quicRejectRules = [
    "AND,((NETWORK,UDP),(DST-PORT,443),(NOT,((OR,((GEOSITE,cn),(GEOIP,CN,no-resolve)))))),REJECT"
  ];

  directRuleProviders = {
    private = mrsProvider "private" "domain" "${metaRules}/geosite/private.mrs";
    private_ip = mrsProvider "private_ip" "ipcidr" "${metaRules}/geoip/private.mrs";
  };
  # 须排在拦截与服务规则前，避免内网流量被误拦。
  privateRules = [
    "RULE-SET,private,DIRECT"
    "RULE-SET,private_ip,DIRECT,no-resolve"
  ];

  cnDirectRules = [
    "GEOSITE,cn,DIRECT"
    "GEOIP,CN,DIRECT,no-resolve"
  ];

  base =
    {
      port,
      allowLan,
      controllerPort,
      ipv6,
      tun,
      secret,
      foreignDNS,
      fakeIPFilter ? [ "rule-set:private" ],
    }:
    {
      mixed-port = port;
      allow-lan = allowLan;
      bind-address = if allowLan then "*" else "127.0.0.1";
      mode = "rule";
      log-level = "info";
      inherit ipv6;
      unified-delay = true;
      tcp-concurrent = true;
      keep-alive-idle = 30;
      keep-alive-interval = 15;
      external-controller = "${
        if !allowLan then
          "127.0.0.1"
        else if ipv6 then
          "[::]"
        else
          "0.0.0.0"
      }:${toString controllerPort}";
      inherit secret;
      profile = {
        store-selected = true;
        store-fake-ip = tun.enable;
      };

      tun = lib.optionalAttrs tun.enable {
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

      geox-url = {
        geoip = "https://fastly.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@release/geoip.dat";
        geosite = "https://fastly.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@release/geosite.dat";
        mmdb = "https://fastly.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@release/geoip.metadb";
      };
      geo-auto-update = true;
      geo-update-interval = 24;

      ntp = {
        enable = true;
        write-to-system = false;
        server = "ntp.aliyun.com";
        port = 123;
        interval = 60;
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
        inherit ipv6;
        default-nameserver = chinaNameservers;
        proxy-server-nameserver = chinaDNS;
        nameserver = foreignDNS;
        nameserver-policy."geosite:cn" = chinaDNS;
        direct-nameserver = chinaNameservers;
        use-system-hosts = true;
        cache-algorithm = "arc";
      }
      // lib.optionalAttrs tun.enable (
        {
          enhanced-mode = "fake-ip";
          fake-ip-range = "198.18.0.1/16";
          fake-ip-filter = fakeIPFilter;
        }
        // lib.optionalAttrs ipv6 {
          # 默认 ULA 落在 tunExcludes 的 fc00::/7，改用 RFC 5180 网段避开排除列表。
          fake-ip-range6 = "2001:2::/48";
        }
      );
    };

  mkOptions =
    {
      seedOnly ? false,
    }:
    {
      port = lib.mkOption {
        type = lib.types.port;
        default = 7890;
        description =
          "Mixed (HTTP/SOCKS) proxy port."
          + lib.optionalString seedOnly " Baked into the initial config; edit the config file after seeding.";
      };

      controllerPort = lib.mkOption {
        type = lib.types.port;
        default = 9090;
        description =
          "external-controller port; zashboard is served on the same port under /ui."
          + lib.optionalString seedOnly " Baked into the initial config; edit the config file after seeding.";
      };

      allowLan = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description =
          "Listen on all interfaces and open the firewall for LAN clients and the dashboard."
          + lib.optionalString seedOnly " Listen address is baked into the initial config; firewall ports follow `port` and `controllerPort`.";
      };

      lanInterface = lib.mkOption {
        type = lib.types.nullOr lib.types.nonEmptyStr;
        default = null;
        example = "eth0";
        description =
          "Interface to scope `allowLan` firewall ports"
          + lib.optionalString (!seedOnly) " and `gateway` DNAT/forward rules"
          + " to. Null opens ports on all interfaces.";
      };

      tun.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description =
          if seedOnly then
            "Enable TUN in the initial config. The service keeps CAP_NET_ADMIN regardless, because the hand-edited config may enable TUN later."
          else
            "Route this host's traffic and DNS through TUN and fake-ip. Disable for a mixed-port proxy that leaves host traffic untouched.";
      };

      ipv6 = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description =
          "Resolve AAAA and connect over IPv6. Enable only with working host IPv6."
          + lib.optionalString seedOnly " Baked into the initial config; edit the config file after seeding.";
      };
    };

  mkAssertions = optionPath: cfg: enableIPv6: [
    {
      assertion = cfg.port != cfg.controllerPort;
      message = "${optionPath}.port and controllerPort must differ.";
    }
    {
      assertion = cfg.ipv6 -> enableIPv6;
      message = "${optionPath}.ipv6 requires networking.enableIPv6.";
    }
  ];

  mkLanFirewall =
    cfg:
    lib.mkIf cfg.allowLan (
      let
        ports = [
          cfg.port
          cfg.controllerPort
        ];
      in
      if cfg.lanInterface != null then
        { interfaces.${cfg.lanInterface}.allowedTCPPorts = ports; }
      else
        { allowedTCPPorts = ports; }
    );

  # 上游以 DynamicUser 将状态存于 /var/lib/private/mihomo（已持久化），不另登记 preservation。
  mkService =
    {
      configFile,
      tunMode,
    }:
    {
      enable = true;
      inherit configFile tunMode;
      webui = pkgs.zashboard;
    };

  mkSystemdService =
    {
      skipIpv6Check ? false,
    }:
    {
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = 5;
      };
      # 启动时接口若尚无全局 IPv6 会停用 IPv6 TUN，见 WA-025。
      environment = lib.optionalAttrs skipIpv6Check {
        SKIP_SYSTEM_IPV6_CHECK = "true";
      };
    };
}
