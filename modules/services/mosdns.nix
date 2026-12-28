{
  config,
  lib,
  lib',
  pkgs,
  ...
}:
let
  cfg = config.services'.mosdns;
  hardening = lib'.systemdHardening;

  stateDir = "/var/lib/mosdns";
  rulesDir = "${stateDir}/rules";

  ruleFiles = {
    "direct-list.txt" = {
      url = "https://cdn.jsdelivr.net/gh/Loyalsoldier/v2ray-rules-dat@release/direct-list.txt";
      minLines = 10000;
    };
    "proxy-list.txt" = {
      url = "https://cdn.jsdelivr.net/gh/Loyalsoldier/v2ray-rules-dat@release/proxy-list.txt";
      minLines = 1000;
    };
    "china-ip.txt" = {
      url = "https://cdn.jsdelivr.net/gh/gaoyifan/china-operator-ip@ip-lists/china.txt";
      minLines = 500;
    };
    "china-ipv6.txt" = {
      url = "https://cdn.jsdelivr.net/gh/gaoyifan/china-operator-ip@ip-lists/china6.txt";
      minLines = 100;
    };
  };

  ensureRules = pkgs.writeShellScript "mosdns-ensure-rules" ''
    set -eu
    export PATH="${lib.makeBinPath [ pkgs.coreutils ]}"
    mkdir -m 0700 -p "${rulesDir}"
    for f in ${lib.concatStringsSep " " (lib.attrNames ruleFiles)}; do
      [ -s "${rulesDir}/$f" ] || touch "${rulesDir}/$f"
    done
  '';

  changedFlag = "${stateDir}/.rules-changed";

  updateRules = pkgs.writeShellScript "mosdns-update-rules" ''
    set -eu
    export PATH="${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.curl
        pkgs.diffutils
        pkgs.gnugrep
      ]
    }"
    rules_dir="${rulesDir}"
    mkdir -m 0700 -p "$rules_dir"
    tmp=$(mktemp -d)
    staged=""
    trap 'rm -rf "$tmp"; [ -z "$staged" ] || rm -f "$staged"' EXIT
    failed=0
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: spec: ''
        if curl -fsSL --max-time 90 --retry 3 --retry-delay 5 -o "$tmp/${name}" "${spec.url}" && [ -s "$tmp/${name}" ]; then
          if grep -Eqi '<(html|!doctype)' "$tmp/${name}" \
            || [ "$(wc -l < "$tmp/${name}")" -lt ${toString spec.minLines} ]; then
            echo "mosdns-rules: ${name} failed validation" >&2
            failed=1
          elif ! cmp -s "$tmp/${name}" "$rules_dir/${name}"; then
            # 同文件系统先写临时文件再 rename，避免并发重启读到截断的规则文件。
            staged=$(mktemp "$rules_dir/.${name}.XXXXXX")
            install -m 0640 "$tmp/${name}" "$staged"
            mv -f "$staged" "$rules_dir/${name}"
            staged=""
            # 每写完一个文件即落标记，中途被中断时下轮仍会触发重启。
            touch "${changedFlag}"
          fi
        else
          echo "mosdns-rules: failed to download ${name}" >&2
          failed=1
        fi
      '') ruleFiles
    )}
    exit "$failed"
  '';

  restartIfChanged = pkgs.writeShellScript "mosdns-restart-if-changed" ''
    set -eu
    export PATH="${
      lib.makeBinPath [
        pkgs.coreutils
        config.systemd.package
      ]
    }"
    if [ -f "${changedFlag}" ] && [ ! -L "${changedFlag}" ]; then
      echo "mosdns-rules: rules changed, restarting mosdns"
      systemctl try-restart mosdns.service
      # 重启成功后才删标记，失败时下轮仍会补做重启。
      rm -f "${changedFlag}"
    fi
  '';

  mosdnsConfig = lib.generators.toYAML { } {
    log.level = "info";
    plugins = [
      {
        tag = "private_domain";
        type = "domain_set";
        args.exps = [
          "internal"
          "local"
          "lan"
          "home.arpa"
          "invalid"
          "test"
          "example"
          "0.in-addr.arpa"
          "10.in-addr.arpa"
          "127.in-addr.arpa"
          "254.169.in-addr.arpa"
          "168.192.in-addr.arpa"
          "255.255.255.255.in-addr.arpa"
          "c.f.ip6.arpa"
          "d.f.ip6.arpa"
          "8.e.f.ip6.arpa"
          "9.e.f.ip6.arpa"
          "a.e.f.ip6.arpa"
          "b.e.f.ip6.arpa"
          "0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.ip6.arpa"
          "1.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.ip6.arpa"
        ]
        ++ map (n: "${toString n}.172.in-addr.arpa") (lib.range 16 31)
        ++ map (n: "${toString n}.100.in-addr.arpa") (lib.range 64 127);
      }
      {
        tag = "cn_domain";
        type = "domain_set";
        args.files = [ "${rulesDir}/direct-list.txt" ];
      }
      {
        tag = "proxy_domain";
        type = "domain_set";
        args.files = [ "${rulesDir}/proxy-list.txt" ];
      }
      {
        tag = "cn_ip";
        type = "ip_set";
        args.files = [
          "${rulesDir}/china-ip.txt"
          "${rulesDir}/china-ipv6.txt"
        ];
      }

      {
        tag = "china_forward";
        type = "forward";
        args = {
          concurrent = 2;
          upstreams = [
            {
              tag = "ali";
              addr = "udp://223.5.5.5";
            }
            {
              tag = "dnspod";
              addr = "udp://119.29.29.29";
            }
          ];
        };
      }
      {
        tag = "remote_forward";
        type = "forward";
        args = {
          concurrent = 2;
          upstreams = [
            {
              tag = "google_doh";
              addr = "https://dns.google/dns-query";
              bootstrap = "223.5.5.5";
            }
            {
              tag = "cf_doh";
              addr = "https://dns.cloudflare.com/dns-query";
              bootstrap = "223.5.5.5";
            }
          ];
        };
      }

      {
        tag = "cache";
        type = "cache";
        args = {
          size = 8192;
          lazy_cache_ttl = 3600;
          dump_file = "${stateDir}/cache.dump";
          dump_interval = 600;
        };
      }

      {
        tag = "china_seq";
        type = "sequence";
        args = [
          { exec = "prefer_ipv4"; }
          { exec = "$china_forward"; }
        ];
      }
      {
        tag = "remote_seq";
        type = "sequence";
        args = [
          { exec = "prefer_ipv4"; }
          { exec = "$remote_forward"; }
        ];
      }
      {
        tag = "china_verify_seq";
        type = "sequence";
        args = [
          { exec = "prefer_ipv4"; }
          { exec = "$china_forward"; }
          {
            # 丢弃非 CN IP 的 A/AAAA 响应以触发 split_fallback；非 IP 与 NXDOMAIN 保留。
            matches = [
              "qtype 1 28"
              "has_wanted_ans"
              "!resp_ip $cn_ip"
            ];
            exec = "drop_resp";
          }
        ];
      }
      {
        tag = "split_fallback";
        type = "fallback";
        args = {
          primary = "china_verify_seq";
          secondary = "remote_seq";
          always_standby = false;
        };
      }

      {
        tag = "main";
        type = "sequence";
        args = [
          {
            # 置顶越过 cache.dump 旧缓存，避免私网查询外泄并缓存上游畸形响应。
            matches = [ "qname $private_domain" ];
            exec = "reject 3";
          }
          { exec = "$cache"; }
          {
            matches = [ "has_resp" ];
            exec = "accept";
          }
          {
            matches = [ "qname $cn_domain" ];
            exec = "goto china_seq";
          }
          {
            matches = [ "qname $proxy_domain" ];
            exec = "goto remote_seq";
          }
          {
            # resp_ip 仅解析 A/AAAA，无法校验 SVCB/HTTPS；未知域名直走 DoH 防剥离 ECH。
            matches = [ "qtype 64 65" ];
            exec = "goto remote_seq";
          }
          { exec = "$split_fallback"; }
        ];
      }

      {
        tag = "udp_server";
        type = "udp_server";
        args = {
          entry = "main";
          listen = "127.0.0.1:${toString cfg.port}";
        };
      }
      {
        tag = "tcp_server";
        type = "tcp_server";
        args = {
          entry = "main";
          listen = "127.0.0.1:${toString cfg.port}";
        };
      }
    ];
  };

  commonServiceConfig = hardening.mkDefaults hardening.service // {
    User = "mosdns";
    Group = "mosdns";
    ReadWritePaths = [ stateDir ];
    UMask = "0027";
  };
in
{
  options.services'.mosdns = {
    enable = lib.mkEnableOption "mosdns DNS forwarder with China/foreign split";

    port = lib.mkOption {
      type = lib.types.ints.between 1024 65535;
      default = 5335;
      description = "Unprivileged loopback UDP/TCP port mosdns listens on.";
    };
  };

  config = lib.mkIf cfg.enable {
    users.groups.mosdns = { };
    users.users.mosdns = {
      isSystemUser = true;
      group = "mosdns";
    };

    systemd = {
      # 启用持久化时由 preservation 创建，禁用时由此补建以免重复规则。
      tmpfiles.rules = lib.optional (
        !config.hardware'.persistence.enable
      ) "d ${stateDir} 0700 mosdns mosdns -";

      services = {
        mosdns = {
          description = "mosdns DNS forwarder";
          documentation = [ "https://irine-sistiana.gitbook.io/mosdns-wiki/" ];
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          wantedBy = [ "multi-user.target" ];
          serviceConfig = commonServiceConfig // {
            ExecStartPre = ensureRules;
            ExecStart = "${lib.getExe pkgs.mosdns} start -c ${pkgs.writeText "mosdns-config.yaml" mosdnsConfig}";
            Restart = "on-failure";
            RestartSec = "5s";
            RestrictAddressFamilies = [
              "AF_INET"
              "AF_INET6"
            ];
          };
        };

        mosdns-rules-update = {
          description = "Update mosdns rule files (geosite/geoip)";
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          serviceConfig = commonServiceConfig // {
            Type = "oneshot";
            ExecStart = updateRules;
            # ExecStartPost 仅在 ExecStart 成功时运行；部分下载失败时仍须按已写入规则重启。
            ExecStopPost = "+${restartIfChanged}";
          };
        };
      };

      timers.mosdns-rules-update = {
        description = "Daily refresh of mosdns rule files";
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnBootSec = "1min";
          OnUnitActiveSec = "24h";
          RandomizedDelaySec = "5min";
        };
      };
    };

    preservation'.os.directories = [
      {
        directory = stateDir;
        user = "mosdns";
        group = "mosdns";
      }
    ];
  };
}
