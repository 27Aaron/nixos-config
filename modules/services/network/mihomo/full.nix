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
    mkService
    rejectRuleProviders
    rejectRules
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
    interval = 600;
    timeout = 3000;
    max-failed-times = 3;
    lazy = true;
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
  serviceRules = [
    "DOMAIN-KEYWORD,datadog,AI"
    "DOMAIN-KEYWORD,sentry,AI"
    "DOMAIN-KEYWORD,sift,AI"
    "DOMAIN-KEYWORD,siri,AI"
    "RULE-SET,Anthropic,AI"
    "RULE-SET,Anthropic_ip,AI,no-resolve"
    "RULE-SET,AppleAI,AI"
    "RULE-SET,AI,AI"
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
      ]
      ++ [
        (regionGroup "HKG" "Hong_Kong" "(?i)(🇭🇰|香港|Hong.?Kong|\\bHKG\\b|\\bHK\\b)")
        (regionGroup "JPN" "Japan" "(?i)(🇯🇵|日本|东京|東京|大阪|Japan|\\bJPN\\b|\\bJP\\b)")
        (regionGroup "SGP" "Singapore" "(?i)(🇸🇬|新加坡|狮城|Singapore|\\bSGP\\b|\\bSG\\b)")
        (regionGroup "USA" "United_States" "(?i)(🇺🇸|美国|美國|United.?States|America|\\bUSA\\b|\\bUS\\b)")
      ];

      rule-providers =
        serviceRuleProviders
        // rejectRuleProviders
        // directRuleProviders
        // {
          proxy = mrsProvider "proxy" "domain" "${metaRules}/geosite/geolocation-!cn.mrs";
        };

      rules =
        privateRules
        ++ rejectRules
        ++ serviceRules
        ++ cnDirectRules
        ++ [
          "RULE-SET,proxy,Proxies"
          "MATCH,Proxies"
        ];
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
        forwarding) and accepts redirected TCP in the firewall. Requires
        `tun.enable`. Note: IPv6 forwarding makes systemd-networkd ignore RAs
        unless `IPv6AcceptRA` is set on the interface.
      '';
    };

    lanInterface = lib.mkOption {
      type = lib.types.nullOr lib.types.nonEmptyStr;
      default = null;
      example = "eth0";
      description = ''
        Interface to scope `allowLan` firewall ports and gateway DNAT rules to.
        Null opens ports on all interfaces.
      '';
    };
  }
  // mkOptions { };

  config = lib.mkIf cfg.enable {
    sops.secrets = {
      mihomo-subscription = {
        sopsFile = secretFile;
        key = "subscription";
        restartUnits = [ "mihomo.service" ];
      };
      mihomo-secret = {
        sopsFile = secretFile;
        key = "secret";
        restartUnits = [ "mihomo.service" ];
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

    # 這個 unit 只在 systemd activation 模式存在;一般 activation 會在服務啟動前完成。
    systemd.services.mihomo = lib.mkMerge [
      {
        serviceConfig = {
          Restart = "on-failure";
          RestartSec = 5;
        };
      }
      (lib.mkIf config.sops.useSystemdActivation {
        after = [ "sops-install-secrets.service" ];
        wants = [ "sops-install-secrets.service" ];
      })
      (lib.mkIf cfg.ipv6 {
        # mihomo 啟動時若 eth0 尚無全域 IPv6 會停用 IPv6 TUN;見 WA-025。
        environment.SKIP_SYSTEM_IPV6_CHECK = "true";
      })
    ];

    networking.firewall = lib.mkMerge [
      (lib.mkIf (cfg.allowLan && cfg.lanInterface == null) {
        allowedTCPPorts = [
          cfg.port
          cfg.controllerPort
        ];
      })
      (lib.mkIf (cfg.allowLan && cfg.lanInterface != null) {
        interfaces.${cfg.lanInterface}.allowedTCPPorts = [
          cfg.port
          cfg.controllerPort
        ];
      })
      # auto-redirect 於 PREROUTING 將區網 TCP 轉至本機臨時埠(須靠 DNAT 規則在 INPUT 放行);
      # UDP/DNS 轉送進 TUN 需 ip_forward(服務受 ProtectKernelTunables 限制無法自設 sysctl)。
      (lib.mkIf cfg.gateway {
        extraInputRules = ''
          ${
            lib.optionalString (cfg.lanInterface != null) ''iifname "${cfg.lanInterface}" ''
          }meta l4proto tcp ct status dnat accept
        '';
      })
    ];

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
    ];

    # 不另登記持久化:DynamicUser 狀態位於 /var/lib/private/mihomo(已由 hardware'.persistence 涵蓋)。
  };
}
