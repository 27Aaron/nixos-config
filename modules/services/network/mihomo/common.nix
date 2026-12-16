{ lib }:
let
  metaRules = "https://fastly.jsdelivr.net/gh/MetaCubeX/meta-rules-dat@meta/geo";

  # behavior 為必填(缺則啟動失敗):geosite .mrs 為 domain 集合,geoip .mrs 為 ipcidr 集合,不可混用。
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

  # 區網與鏈路本地位址略過 TUN,避免 SSH 與內部服務繞進代理。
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

  # 此版 nixpkgs 的 toYAML 即 toJSON,改於建置期轉區塊式 YAML(無 IFD);quoteSops 為 <SOPS:…> 加引號以防含冒號破壞語法。
  # secret 值若含引號、反斜線或換行仍會破壞 YAML,因此 sops 內請使用 URL 或 hex 等格式。
  toBlockYaml =
    {
      pkgs,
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
        json = lib.generators.toYAML { } data;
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

  # 擋廣告與境外 QUIC。
  rejectRuleProviders = {
    ads = mrsProvider "ads" "domain" "${metaRules}/geosite/category-ads-all.mrs";
  };
  rejectRules = [
    "RULE-SET,ads,REJECT"
    "AND,((NETWORK,UDP),(DST-PORT,443),(NOT,((OR,((GEOSITE,cn),(GEOIP,CN,no-resolve)))))),REJECT"
  ];

  # 私有網域與中國大陸直連。
  directRuleProviders = {
    private = mrsProvider "private" "domain" "${metaRules}/geosite/private.mrs";
    private_ip = mrsProvider "private_ip" "ipcidr" "${metaRules}/geoip/private.mrs";
  };
  # 私有網域與位址優先直連,避免 QUIC 拒絕與服務規則誤判內網流量。
  privateRules = [
    "RULE-SET,private,DIRECT"
    "RULE-SET,private_ip,DIRECT,no-resolve"
  ];

  # 中國大陸直連。
  cnDirectRules = [
    "GEOSITE,cn,DIRECT"
    "GEOIP,CN,DIRECT,no-resolve"
  ];

  # 兩種設定檔共用的骨幹。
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
      external-controller =
        if allowLan then
          if ipv6 then "[::]:${toString controllerPort}" else "0.0.0.0:${toString controllerPort}"
        else
          "127.0.0.1:${toString controllerPort}";
      inherit secret;
      profile.store-selected = true;
      profile.store-fake-ip = tun.enable;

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
          # 預設 ULA fake-ip6 落在 tunExcludes 的 fc00::/7;改用不在排除清單的 benchmarking 段。
          fake-ip-range6 = "2001:2::/48";
        }
      );
    };

  # full 與 lite 共用的選項;seedOnly 補充「只有初次寫入生效」的說明。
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
          if seedOnly then
            "Listen on all interfaces in the initial config; open firewall.tcpPorts for LAN clients."
          else
            "Listen on all interfaces and open the firewall for LAN clients and the dashboard.";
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

  # 共用的服務骨幹;configFile 與 tunMode 由變體決定。
  mkService =
    {
      pkgs,
      configFile,
      tunMode,
    }:
    {
      enable = true;
      inherit configFile tunMode;
      webui = pkgs.zashboard;
    };
}
