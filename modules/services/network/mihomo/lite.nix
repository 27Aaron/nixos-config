{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services'.mihomo-lite;
  inherit (import ./common.nix { inherit lib; })
    testUrl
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

  foreignDNS = [
    "https://dns.cloudflare.com/dns-query#Proxy"
    "https://dns.google/dns-query#Proxy"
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
      # 首次初始化時由 mihomo-config 替換為隨機密鑰,不進 Nix store。
      secret = "__MIHOMO_SECRET_PLACEHOLDER__";
    }
    // {
      # 不帶訂閱;節點直接寫入初始化後的設定檔,由 include-all 帶入 Proxy。
      proxy-groups = [
        {
          name = "Proxy";
          type = "select";
          include-all = true;
          url = testUrl;
          icon = "https://github.com/Koolson/Qure/raw/master/IconSet/Color/Proxy.png";
          proxies = [ "DIRECT" ];
        }
      ];

      rule-providers = rejectRuleProviders // directRuleProviders;

      # 其餘全部走 Proxy。
      rules = privateRules ++ rejectRules ++ cnDirectRules ++ [ "MATCH,Proxy" ];
    };

  # 檔首說明供後續手動維護參考;屬性集鍵會依名稱排序。
  initialConfig = toBlockYaml {
    inherit pkgs;
    name = "mihomo-lite-initial.yaml";
    data = mihomoConfig;
    header = ''
      # 首次部署自動生成,之後以這份檔案為準,直接手動編輯,rebuild 不會覆蓋。
      # secret 已在首次部署時隨機產生;修改後執行 `systemctl restart mihomo` 生效。
      # 加節點寫在 proxies: 或 proxy-providers:;Proxy 群組的 include-all 會帶入。
    '';
  };
in
{
  options.services'.mihomo-lite = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether to run mihomo as a plain global proxy (ad, private, and
        China-direct rules, plus a single Proxy group). Seeded once at
        /etc/mihomo/config.yaml and hand-edited afterwards.
      '';
    };

    firewall = {
      tcpPorts = lib.mkOption {
        type = lib.types.listOf lib.types.port;
        default = [ ];
        description = ''
          TCP ports to open in the firewall. The seeded config is hand-edited
          afterwards, so this is not derived from port and controllerPort;
          keep them in sync when editing the config file.
        '';
      };

      lanInterface = lib.mkOption {
        type = lib.types.nullOr lib.types.nonEmptyStr;
        default = null;
        example = "eth0";
        description = ''
          Interface to scope `firewall.tcpPorts` to. Null opens them on all
          interfaces.
        '';
      };
    };
  }
  // mkOptions { seedOnly = true; };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.port != cfg.controllerPort;
        message = "services'.mihomo-lite.port and controllerPort must differ.";
      }
    ];

    # 與 full.nix 區隔:僅初始化基礎規則與單一 Proxy 群組,之後以 /etc/mihomo/config.yaml 為準,rebuild 與重開機皆不覆寫。
    # 上游以 LoadCredential 由 root 讀取後交給 DynamicUser,故 0600/0700 不影響啟動。
    # 不走 activationScripts(live switch 時 preservation bind mount 晚於 activation 會遮蔽檔案),
    # 改以 oneshot 排在掛載後、mihomo 前。
    systemd.services.mihomo-config = {
      description = "Seed the hand-edited mihomo config once";
      wantedBy = [ "mihomo.service" ];
      before = [ "mihomo.service" ];
      unitConfig.RequiresMountsFor = lib.optionals config.hardware'.persistence.enable [
        "/etc/mihomo"
      ];
      path = [
        pkgs.coreutils
        pkgs.gnused
      ];
      serviceConfig = {
        Type = "oneshot";
        ConfigurationDirectory = "mihomo";
        ConfigurationDirectoryMode = "0700";
        UMask = "0077";
        CapabilityBoundingSet = [ "" ];
        NoNewPrivileges = true;
        PrivateTmp = true;
        PrivateNetwork = true;
        PrivateDevices = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectKernelLogs = true;
        ProtectControlGroups = true;
        ProtectClock = true;
        ProtectHostname = true;
        LockPersonality = true;
        RestrictAddressFamilies = [ "AF_UNIX" ];
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        SystemCallArchitectures = "native";
        SystemCallFilter = [ "@system-service" ];
      };
      script = ''
        set -eu
        if [ ! -e /etc/mihomo/config.yaml ]; then
          secret=$(od -An -tx1 -N24 /dev/urandom | tr -d ' \n')
          tmp=$(mktemp /etc/mihomo/.config.yaml.XXXXXX)
          trap 'rm -f "$tmp"' EXIT
          sed "s/__MIHOMO_SECRET_PLACEHOLDER__/\"$secret\"/" ${initialConfig} > "$tmp"
          [ -s "$tmp" ] || { echo "mihomo-config: empty config" >&2; exit 1; }
          mv "$tmp" /etc/mihomo/config.yaml
        fi
      '';
    };

    # 設定檔 seed 後可手動啟用 TUN,一律保留建立裝置所需的能力。
    services.mihomo = mkService {
      inherit pkgs;
      configFile = "/etc/mihomo/config.yaml";
      tunMode = true;
    };

    systemd.services.mihomo = {
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = 5;
      };
      # mihomo 啟動時若 eth0 尚無全域 IPv6 會停用 IPv6 TUN;見 WA-025。
      environment = lib.optionalAttrs cfg.ipv6 {
        SKIP_SYSTEM_IPV6_CHECK = "true";
      };
    };

    # 持久化整個目錄以支援編輯器 rename() 原子寫入(單檔 bind mount 會報 EBUSY);含訂閱與密鑰,設 0700。
    preservation'.os.directories = [
      {
        directory = "/etc/mihomo";
        mode = "0700";
      }
    ];

    networking.firewall = lib.mkMerge [
      (lib.mkIf (cfg.firewall.lanInterface == null) {
        allowedTCPPorts = cfg.firewall.tcpPorts;
      })
      (lib.mkIf (cfg.firewall.lanInterface != null) {
        interfaces.${cfg.firewall.lanInterface}.allowedTCPPorts = cfg.firewall.tcpPorts;
      })
    ];

    # 不另登記持久化:DynamicUser 狀態位於 /var/lib/private/mihomo(已由 hardware'.persistence 涵蓋)。
  };
}
