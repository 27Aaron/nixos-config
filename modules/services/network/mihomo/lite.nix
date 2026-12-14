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
      # 首次種入時由 mihomo-config 換成隨機密鑰,不把機密寫進 Nix store。
      secret = "__MIHOMO_SECRET_PLACEHOLDER__";
    }
    // {
      # 沒有訂閱。節點之後直接寫進種下的檔案,include-all 會帶進 Proxy。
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

  # 檔首說明留給之後手動改的人;屬性集沒有書寫順序,鍵會按名稱排序。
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
        Whether to run mihomo as a plain global proxy (basic ad, private, and
        China-direct rules, everything else into a single Proxy group). The
        config is seeded once at /etc/mihomo/config.yaml and hand-edited
        afterwards.
      '';
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 7890;
      description = ''
        Mixed (HTTP/SOCKS) proxy port; baked into the seeded config and
        opened in the firewall when allowLan is on. After the seed exists,
        change the port in the file itself.
      '';
    };

    controllerPort = lib.mkOption {
      type = lib.types.port;
      default = 9090;
      description = ''
        external-controller port; zashboard is served on the same port under
        /ui. Baked into the seeded config and opened in the firewall when
        allowLan is on.
      '';
    };

    allowLan = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Listen on all interfaces and open the firewall, so LAN clients can
        use this host as their proxy and reach the dashboard. Also baked into
        the seeded config.
      '';
    };

    tun.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Whether the seeded config enables TUN and the service is granted
        CAP_NET_ADMIN. After the seed exists the file is authoritative; this
        only matters for fresh installs.
      '';
    };

    ipv6 = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Whether mihomo resolves AAAA and connects over IPv6, baked into the
        seeded config. Only turn on when the host itself has working IPv6 at
        the kernel level; otherwise connections black-hole. After the seed
        exists, change it in the file.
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

    # 與 full.nix 分工:那份用 sops 的訂閱做完整分流;這份種下同一套基礎
    # 設定,但只有廣告、私有網域與中國大陸直連,以及單一 Proxy 群組,之後手動編輯。

    # 只種一次,之後 /etc/mihomo/config.yaml 是權威設定,rebuild 與重開機都
    # 不會覆寫。上游模組以 LoadCredential 在啟動時請 root 讀取 configFile,
    # 再交給 DynamicUser 的 mihomo,因此 0600 的檔案與 0700 的目錄不影響
    # 服務讀取;訂閱連結等機密只存在 LUKS 加密的持久卷上,不走 sops。
    # 種子不走 activationScripts:live switch 時 preservation 的 bind mount
    # 晚於 activation 啟動,種下的檔案會被掛載遮蔽,LoadCredential 讀不到;
    # 改用 oneshot,明確排在掛載之後、mihomo 之前。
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
      tunMode = cfg.tun.enable;
    };

    # 持久化整個目錄而非單一檔案:編輯器以 rename() 原子寫入,單檔 bind
    # mount 會以 EBUSY 失敗。檔案含訂閱連結與控制器密鑰,目錄維持 0700。
    preservation'.os.directories = lib.mkIf config.hardware'.persistence.enable [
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

    # 不需要另外登記持久化:上游模組用 DynamicUser,狀態在
    # /var/lib/private/mihomo,已由 hardware'.persistence 涵蓋。
  };
}
