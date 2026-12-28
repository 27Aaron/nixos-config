{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services'.mihomo;
  common = import ./common.nix { inherit lib pkgs; };

  secretFile = "${inputs.secrets}/services/mihomo.yaml";

  foreignDNS = [
    "https://dns.cloudflare.com/dns-query#Proxies"
    "https://dns.google/dns-query#Proxies"
  ];

  iconBase = "https://github.com/Koolson/Qure/raw/master/IconSet/Color";

  regionGroup = region: icon: filter: {
    name = region;
    inherit filter;
    type = "url-test";
    url = common.testUrl;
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
    url = common.testUrl;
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

  customRules = "https://fastly.jsdelivr.net/gh/27Aaron/ProxyRules@custom/Rules";

  serviceRuleProviders = {
    AI = common.mrsProvider "AI" "domain" "${common.metaRules}/geosite/category-ai-!cn.mrs";
    Anthropic = common.mrsProvider "anthropic" "domain" "${customRules}/Anthropic/Anthropic.mrs";
    Anthropic_ip =
      common.mrsProvider "anthropic_ip" "ipcidr"
        "${customRules}/Anthropic/Anthropic.ipcidr.mrs";
    AppleAI = common.mrsProvider "appleai" "domain" "${customRules}/AppleAI/AppleAI.mrs";

    ApplePush = common.mrsProvider "applepush" "domain" "${customRules}/ApplePush/ApplePush.mrs";
    ApplePush_ip =
      common.mrsProvider "applepush_ip" "ipcidr"
        "${customRules}/ApplePush/ApplePush.ipcidr.mrs";

    google = common.mrsProvider "google" "domain" "${common.metaRules}/geosite/google.mrs";
    google_ip = common.mrsProvider "google_ip" "ipcidr" "${common.metaRules}/geoip/google.mrs";
    telegram = common.mrsProvider "telegram" "domain" "${common.metaRules}/geosite/telegram.mrs";
    telegram_ip = common.mrsProvider "telegram_ip" "ipcidr" "${common.metaRules}/geoip/telegram.mrs";
    twitter = common.mrsProvider "twitter" "domain" "${common.metaRules}/geosite/twitter.mrs";
    twitter_ip = common.mrsProvider "twitter_ip" "ipcidr" "${common.metaRules}/geoip/twitter.mrs";
    steam = common.mrsProvider "steam" "domain" "${common.metaRules}/geosite/steam.mrs";
    steam_cn = common.mrsProvider "steam_cn" "domain" "${common.metaRules}/geosite/steam@cn.mrs";
  };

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

  mihomoConfig =
    common.base {
      inherit (cfg)
        port
        allowLan
        controllerPort
        ipv6
        tun
        ;
      inherit foreignDNS;
      fakeIPFilter = [
        "rule-set:private"
        "geosite:cn"
      ];
      secret = config.sops.placeholder.mihomo-secret;
    }
    // {
      proxy-providers.subscription = {
        type = "http";
        url = config.sops.placeholder.mihomo-subscription;
        interval = 3600;
        path = "./providers/subscription.yaml";
        health-check = {
          enable = true;
          url = common.testUrl;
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

      rule-providers = serviceRuleProviders // common.rejectRuleProviders // common.directRuleProviders;

      # aiRules 排在 adRejectRules 之前，防止 category-ads-all 误杀 statsig、sentry、datadog 等 AI 依赖域名。
      rules =
        common.privateRules
        ++ common.quicRejectRules
        ++ aiRules
        ++ common.adRejectRules
        ++ serviceRules
        ++ common.cnDirectRules
        ++ [ "MATCH,Proxies" ];
    };

  mihomoConfigFile = common.toBlockYaml {
    name = "mihomo.yaml";
    data = mihomoConfig;
    quoteSops = true;
  };
in
{
  options.services'.mihomo = {
    enable = lib.mkEnableOption "mihomo proxy with the zashboard web UI";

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
  }
  // common.mkOptions { };

  config = lib.mkIf cfg.enable {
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

    services.mihomo = common.mkService {
      configFile = config.sops.templates."mihomo.yaml".path;
      tunMode = cfg.tun.enable;
    };

    systemd.services.mihomo = common.mkSystemdService {
      skipIpv6Check = cfg.ipv6;
    };

    networking.firewall = lib.mkMerge [
      (common.mkLanFirewall cfg)
      # auto-redirect 在 PREROUTING 把局域网 TCP 转到本机临时端口，须在 INPUT 放行 DNAT 流量；
      # 同时开启 filterForward，仅放行来自局域网接口的转发流量。
      (lib.mkIf cfg.gateway {
        filterForward = true;
        extraInputRules = ''
          ${
            lib.optionalString (cfg.lanInterface != null) ''iifname "${cfg.lanInterface}" ''
          }meta l4proto tcp ct status dnat accept
        '';
        extraForwardRules = ''
          ${lib.optionalString (cfg.lanInterface != null) ''iifname "${cfg.lanInterface}" ''}accept
        '';
      })
    ];

    # UDP/DNS 转发进 TUN 需 ip_forward；服务受 ProtectKernelTunables 限制无法自设。
    boot.kernel.sysctl = lib.mkIf cfg.gateway (
      {
        "net.ipv4.ip_forward" = 1;
      }
      // lib.optionalAttrs cfg.ipv6 {
        "net.ipv6.conf.all.forwarding" = 1;
      }
    );

    assertions = common.mkAssertions "services'.mihomo" cfg config.networking.enableIPv6 ++ [
      {
        assertion = cfg.gateway -> cfg.tun.enable;
        message = "services'.mihomo.gateway requires tun.enable.";
      }
    ];
  };
}
