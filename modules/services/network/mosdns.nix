{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services'.mosdns;

  stateDir = "/var/lib/mosdns";
  rulesDir = "${stateDir}/rules";

  # 驗證失敗時保留舊檔,避免 HTTP 錯誤頁或截斷內容覆蓋可用規則。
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
    ${pkgs.coreutils}/bin/mkdir -p "${rulesDir}"
    for f in ${lib.concatStringsSep " " (lib.attrNames ruleFiles)}; do
      if [ ! -s "${rulesDir}/$f" ]; then
        ${pkgs.coreutils}/bin/touch "${rulesDir}/$f"
      fi
    done
  '';

  changedFlag = "${stateDir}/.rules-changed";

  updateRules = pkgs.writeShellScript "mosdns-update-rules" ''
    set -eu
    rules_dir="${rulesDir}"
    ${pkgs.coreutils}/bin/mkdir -p "$rules_dir"
    tmp=$(${pkgs.coreutils}/bin/mktemp -d)
    trap '${pkgs.coreutils}/bin/rm -rf "$tmp"' EXIT
    failed=0
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: spec: ''
        if ${lib.getExe pkgs.curl} -fsSL --max-time 90 --retry 3 --retry-delay 5 -o "$tmp/${name}" "${spec.url}" && [ -s "$tmp/${name}" ]; then
          if ${pkgs.gnugrep}/bin/grep -Eqi '<(html|!doctype)' "$tmp/${name}" \
            || [ "$(${pkgs.coreutils}/bin/wc -l < "$tmp/${name}")" -lt ${toString spec.minLines} ]; then
            echo "mosdns-rules: ${name} failed validation" >&2
            failed=1
          elif ! ${pkgs.diffutils}/bin/cmp -s "$tmp/${name}" "$rules_dir/${name}"; then
            ${pkgs.coreutils}/bin/install -m 0640 "$tmp/${name}" "$rules_dir/${name}"
            # 每寫入一個檔案就標記,程序被中斷時下輪仍會觸發重啟。
            ${pkgs.coreutils}/bin/touch "${changedFlag}"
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
    if [ -f "${changedFlag}" ] && [ ! -L "${changedFlag}" ]; then
      ${pkgs.coreutils}/bin/rm -f "${changedFlag}"
      echo "mosdns-rules: rules changed, restarting mosdns"
      ${config.systemd.package}/bin/systemctl try-restart mosdns.service
    fi
  '';

  # 中國/國外分流:
  #   geosite:cn    -> 中國 UDP DNS(ali + dnspod,並發)
  #   geosite:proxy -> 直連 Google 與 Cloudflare DoH
  #   其餘          -> 先問中國上游;答案沒有 CN IP(被污染/國外主機)
  #                    就改走遠端 DoH。
  # bootstrap 只用來解析 DoH 伺服器的網域,查詢本身走 TLS。
  mosdnsConfig = lib.generators.toYAML { } {
    log.level = "info";
    plugins = [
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
        # prefer_ipv4:雙棧域名略過 AAAA,純 IPv6 域名不受影響。
        type = "sequence";
        args = [
          { exec = "prefer_ipv4"; }
          { exec = "$china_forward"; }
        ];
      }
      {
        tag = "remote_seq";
        # 同 china_seq 的 prefer_ipv4。
        type = "sequence";
        args = [
          { exec = "prefer_ipv4"; }
          { exec = "$remote_forward"; }
        ];
      }
      # 查中國上游,無 CN IP 則丟棄並觸發 fallback 第二路(遠端 DoH)。
      {
        tag = "china_verify_seq";
        type = "sequence";
        args = [
          { exec = "prefer_ipv4"; }
          { exec = "$china_forward"; }
          {
            matches = [ "!resp_ip $cn_ip" ];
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

    systemd.tmpfiles.rules = [
      "d ${stateDir} 0700 mosdns mosdns -"
      "d ${rulesDir} 0700 mosdns mosdns -"
    ];

    systemd.services.mosdns = {
      description = "mosdns DNS forwarder";
      documentation = [ "https://irine-sistiana.gitbook.io/mosdns-wiki/" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        User = "mosdns";
        Group = "mosdns";
        ExecStartPre = ensureRules;
        ExecStart = "${lib.getExe pkgs.mosdns} start -c ${pkgs.writeText "mosdns-config.yaml" mosdnsConfig}";
        Restart = "on-failure";
        RestartSec = "5s";
        CapabilityBoundingSet = [ "" ];
        NoNewPrivileges = true;
        PrivateTmp = true;
        PrivateDevices = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectKernelLogs = true;
        ProtectControlGroups = true;
        ProtectClock = true;
        ProtectHostname = true;
        ReadWritePaths = [ stateDir ];
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
        ];
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        LockPersonality = true;
        MemoryDenyWriteExecute = true;
        SystemCallArchitectures = "native";
        UMask = "0027";
      };
    };

    # 以沙箱化的 mosdns 身分更新規則,僅在 ExecStopPost 以 + 提權重啟服務。
    systemd.services.mosdns-rules-update = {
      description = "Update mosdns rule files (geosite/geoip)";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      serviceConfig = {
        Type = "oneshot";
        User = "mosdns";
        Group = "mosdns";
        ExecStart = updateRules;
        # ExecStartPost 只在 ExecStart 成功時執行;部分下載失敗仍須依已寫入的規則重啟。
        ExecStopPost = "+${restartIfChanged}";
        CapabilityBoundingSet = [ "" ];
        NoNewPrivileges = true;
        PrivateTmp = true;
        PrivateDevices = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectKernelLogs = true;
        ProtectControlGroups = true;
        ProtectClock = true;
        ProtectHostname = true;
        ReadWritePaths = [ stateDir ];
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
          "AF_UNIX"
        ];
        RestrictNamespaces = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        LockPersonality = true;
        MemoryDenyWriteExecute = true;
        SystemCallArchitectures = "native";
        UMask = "0027";
      };
    };

    systemd.timers.mosdns-rules-update = {
      description = "Daily refresh of mosdns rule files";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "1min";
        OnUnitActiveSec = "24h";
        RandomizedDelaySec = "5min";
        # Persistent 只對 OnCalendar 生效;這個 timer 靠 OnBootSec 補跑。
      };
    };

    preservation'.os.directories = [
      {
        directory = stateDir;
        user = "mosdns";
        group = "mosdns";
        mode = "0700";
      }
    ];
  };
}
