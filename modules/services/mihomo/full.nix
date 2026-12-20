{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services'.mihomo;
  inherit (import ./common.nix { inherit lib; })
    testUrl
    mrsProvider
    metaRules
    toBlockYaml
    base
    mkOptions
    mkLanFirewall
    mkService
    mkSystemdService
    rejectRuleProviders
    adRejectRules
    quicRejectRules
    directRuleProviders
    privateRules
    cnDirectRules
    ;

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

  customRules = "https://fastly.jsdelivr.net/gh/27Aaron/ProxyRules@custom/Rules";

  serviceRuleProviders = {
    AI = mrsProvider "AI" "domain" "${metaRules}/geosite/category-ai-!cn.mrs";
    Anthropic = mrsProvider "anthropic" "domain" "${customRules}/Anthropic/Anthropic.mrs";
    Anthropic_ip = mrsProvider "anthropic_ip" "ipcidr" "${customRules}/Anthropic/Anthropic.ipcidr.mrs";
    AppleAI = mrsProvider "appleai" "domain" "${customRules}/AppleAI/AppleAI.mrs";

    ApplePush = mrsProvider "applepush" "domain" "${customRules}/ApplePush/ApplePush.mrs";
    ApplePush_ip = mrsProvider "applepush_ip" "ipcidr" "${customRules}/ApplePush/ApplePush.ipcidr.mrs";

    google = mrsProvider "google" "domain" "${metaRules}/geosite/google.mrs";
    google_ip = mrsProvider "google_ip" "ipcidr" "${metaRules}/geoip/google.mrs";
    telegram = mrsProvider "telegram" "domain" "${metaRules}/geosite/telegram.mrs";
    telegram_ip = mrsProvider "telegram_ip" "ipcidr" "${metaRules}/geoip/telegram.mrs";
    twitter = mrsProvider "twitter" "domain" "${metaRules}/geosite/twitter.mrs";
    twitter_ip = mrsProvider "twitter_ip" "ipcidr" "${metaRules}/geoip/twitter.mrs";
    steam = mrsProvider "steam" "domain" "${metaRules}/geosite/steam.mrs";
    steam_cn = mrsProvider "steam_cn" "domain" "${metaRules}/geosite/steam@cn.mrs";
  };
  # .mrs domain 規則集不支援 DOMAIN-KEYWORD,於此補齊自訂規則所需項目。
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
    base {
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

      rule-providers = serviceRuleProviders // rejectRuleProviders // directRuleProviders;

      # aiRules 排在 adRejectRules 之前,避免 category-ads-all 誤殺 statsig、sentry、datadog 等 AI 依賴網域。
      rules =
        privateRules
        ++ quicRejectRules
        ++ aiRules
        ++ adRejectRules
        ++ serviceRules
        ++ cnDirectRules
        ++ [ "MATCH,Proxies" ];
    };

  mihomoConfigFile = toBlockYaml {
    inherit pkgs;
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
  // mkOptions { };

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

    services.mihomo = mkService {
      inherit pkgs;
      configFile = config.sops.templates."mihomo.yaml".path;
      tunMode = cfg.tun.enable;
    };

    systemd.services.mihomo = mkSystemdService {
      skipIpv6Check = cfg.ipv6;
    };

    networking.firewall = lib.mkMerge [
      (mkLanFirewall cfg)
      # auto-redirect 於 PREROUTING 將區網 TCP 轉至本機臨時埠,須在 INPUT 放行 DNAT 流量;
      # 同時開啟 filterForward,只放行來自區網介面的轉送流量。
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

    # UDP/DNS 轉送進 TUN 需 ip_forward;服務受 ProtectKernelTunables 限制無法自設。
    boot.kernel.sysctl = lib.mkIf cfg.gateway (
      {
        "net.ipv4.ip_forward" = 1;
      }
      // lib.optionalAttrs cfg.ipv6 {
        "net.ipv6.conf.all.forwarding" = 1;
      }
    );

    assertions = [
      {
        assertion = cfg.port != cfg.controllerPort;
        message = "services'.mihomo.port and controllerPort must differ.";
      }
      {
        assertion = cfg.gateway -> cfg.tun.enable;
        message = "services'.mihomo.gateway requires tun.enable";
      }
      {
        assertion = cfg.ipv6 -> config.networking.enableIPv6;
        message = "services'.mihomo.ipv6 requires networking.enableIPv6.";
      }
    ];
  };
}
