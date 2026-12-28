{
  config,
  lib,
  lib',
  pkgs,
  ...
}:
let
  cfg = config.services'.mihomo-lite;
  hardening = lib'.systemdHardening;
  common = import ./common.nix { inherit lib pkgs; };

  foreignDNS = [
    "https://dns.cloudflare.com/dns-query#Proxy"
    "https://dns.google/dns-query#Proxy"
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
      secret = "__MIHOMO_SECRET_PLACEHOLDER__";
    }
    // {
      proxy-groups = [
        {
          name = "Proxy";
          type = "select";
          include-all = true;
          url = common.testUrl;
          icon = "https://github.com/Koolson/Qure/raw/master/IconSet/Color/Proxy.png";
          proxies = [ "DIRECT" ];
        }
      ];

      rule-providers = common.rejectRuleProviders // common.directRuleProviders;

      rules =
        common.privateRules
        ++ common.quicRejectRules
        ++ common.adRejectRules
        ++ common.cnDirectRules
        ++ [ "MATCH,Proxy" ];
    };

  initialConfig = common.toBlockYaml {
    name = "mihomo-lite-initial.yaml";
    data = mihomoConfig;
    header = ''
      # 首次部署自动生成，之后以此文件为准直接手动编辑，rebuild 不会覆盖。
      # secret 在首次部署时随机生成；修改后执行 `systemctl restart mihomo` 生效。
      # 新增节点写在 proxies: 或 proxy-providers:，Proxy 分组的 include-all 会自动纳入。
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
  }
  // common.mkOptions { seedOnly = true; };

  config = lib.mkIf cfg.enable {
    assertions = common.mkAssertions "services'.mihomo-lite" cfg config.networking.enableIPv6;

    # 用 oneshot 替代 activationScripts：live switch 时 preservation 挂载晚于 activation，会遮蔽已写文件。
    # 上游通过 LoadCredential 以 root 读取配置再交给 DynamicUser，0700/0600 不影响启动。
    systemd.services.mihomo-config = {
      description = "Seed the hand-edited mihomo config once";
      requiredBy = [ "mihomo.service" ];
      before = [ "mihomo.service" ];
      unitConfig.RequiresMountsFor = lib.optionals config.hardware'.persistence.enable [
        "/etc/mihomo"
      ];
      path = [
        pkgs.coreutils
        pkgs.gnused
      ];
      serviceConfig = hardening.mkDefaults hardening.service // {
        Type = "oneshot";
        ConfigurationDirectory = "mihomo";
        ConfigurationDirectoryMode = "0700";
        UMask = "0077";
        PrivateNetwork = true;
        RestrictAddressFamilies = [ "AF_UNIX" ];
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

    # 手动编辑配置后可能开启 TUN，固定启用 tunMode 保留 CAP_NET_ADMIN。
    services.mihomo = common.mkService {
      configFile = "/etc/mihomo/config.yaml";
      tunMode = true;
    };

    # 手动编辑配置后可能开启 IPv6，同时受主机 enableIPv6 门控。
    systemd.services.mihomo = common.mkSystemdService {
      skipIpv6Check = cfg.ipv6 || config.networking.enableIPv6;
    };

    # 持久化整个目录以支持编辑器 rename() 原子写入（单文件 bind mount 会报 EBUSY）。
    preservation'.os.directories = [ "/etc/mihomo" ];

    networking.firewall = common.mkLanFirewall cfg;
  };
}
