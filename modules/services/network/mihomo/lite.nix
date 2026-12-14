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
    rejectRuleProviders
    rejectRules
    directRuleProviders
    directRules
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
      rules = rejectRules ++ directRules ++ [ "MATCH,Proxy" ];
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

    port = lib.mkOption {
      type = lib.types.port;
      default = 7890;
      description = ''
        Mixed (HTTP/SOCKS) proxy port baked into the initial config and opened
        when allowLan is on; edit the config file directly after seeding.
      '';
    };

    controllerPort = lib.mkOption {
      type = lib.types.port;
      default = 9090;
      description = ''
        external-controller port (zashboard at /ui), baked into the initial
        config and opened when allowLan is on.
      '';
    };

    allowLan = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Listen on all interfaces and open the firewall for LAN clients; baked
        into the initial config.
      '';
    };

    tun.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Enable TUN in the initial config. The service keeps CAP_NET_ADMIN
        regardless, because the hand-edited config may enable TUN later.
      '';
    };

    ipv6 = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Resolve AAAA and connect over IPv6 in the initial config. Enable only
        with working host IPv6; edit the file directly after seeding.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.services'.mihomo.enable;
        message = "services'.mihomo-lite and services'.mihomo both manage mihomo; enable one of them.";
      }
      {
        assertion = cfg.port != cfg.controllerPort;
        message = "services'.mihomo-lite.port and controllerPort must differ.";
      }
    ];

    # 與 full.nix 區隔:僅初始化基礎規則與單一 Proxy 群組,之後以 /etc/mihomo/config.yaml 為準,
    # rebuild 與重開機皆不覆寫。上游以 LoadCredential 由 root 讀取後交給 DynamicUser,故 0600/0700 不影響啟動。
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
        NoNewPrivileges = true;
        PrivateTmp = true;
        PrivateNetwork = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectControlGroups = true;
        LockPersonality = true;
        RestrictNamespaces = true;
      };
      script = ''
        if [ ! -e /etc/mihomo/config.yaml ]; then
          secret=$(od -An -tx1 -N24 /dev/urandom | tr -d ' \n')
          tmp=$(mktemp)
          trap 'rm -f "$tmp"' EXIT
          sed "s/__MIHOMO_SECRET_PLACEHOLDER__/$secret/" ${initialConfig} > "$tmp"
          install -m 0600 "$tmp" /etc/mihomo/config.yaml
        fi
      '';
    };

    services.mihomo = {
      enable = true;
      configFile = "/etc/mihomo/config.yaml";
      webui = pkgs.zashboard;
      # 設定檔 seed 後可手動啟用 TUN,一律保留建立裝置所需的能力。
      tunMode = true;
    };

    # 持久化整個目錄以支援編輯器 rename() 原子寫入(單檔 bind mount 會報 EBUSY);含訂閱與密鑰,設 0700。
    preservation'.os.directories = [
      {
        directory = "/etc/mihomo";
        mode = "0700";
      }
    ];

    networking.firewall = lib.mkIf cfg.allowLan {
      allowedTCPPorts = [
        cfg.port
        cfg.controllerPort
      ];
    };

    # 不另登記持久化:DynamicUser 狀態位於 /var/lib/private/mihomo(已由 hardware'.persistence 涵蓋)。
  };
}
