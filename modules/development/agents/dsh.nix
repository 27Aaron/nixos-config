{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.development'.dsh;

  dsh = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.dsh;

  waitForAddress = import ../../../lib/wait-for-address.nix { inherit lib pkgs; };

  # dsh 僅接受單一具體本機 IP,不接受萬用字元;loopback 位址不對外開放。
  loopbackHosts = [
    "localhost"
    "127.0.0.1"
    "::1"
    "[::1]"
  ];
  wildcardHosts = [
    ""
    "0.0.0.0"
    "::"
    "[::]"
  ];
  isLoopback = host: builtins.elem host loopbackHosts || lib.hasPrefix "127." host;
  webOnLan = !(isLoopback cfg.web.bind);
  # HTTP 伺服器 --host 不接受帶方括號的 IPv6 字面值。
  bindHost = lib.removeSuffix "]" (lib.removePrefix "[" cfg.web.bind);
in
{
  options.development'.dsh = {
    enable = lib.mkEnableOption "the DeepSeek dsh agent";

    web = {
      enable = lib.mkEnableOption "the dsh web GUI as a systemd user service";

      bind = lib.mkOption {
        type = lib.types.str;
        default = "127.0.0.1";
        example = "10.10.10.254";
        description = ''
          Local IP for `dsh --profile web --host`; wildcards are rejected. Non-loopback
          binds serve plain HTTP gated only by the startup token; use only on a trusted network.
        '';
      };

      port = lib.mkOption {
        type = lib.types.port;
        default = 3080;
        description = "Port for `dsh --profile web --port` (1024 or above).";
      };

      trustedHosts = lib.mkOption {
        type = lib.types.listOf lib.types.nonEmptyStr;
        default = [ ];
        example = [ "selene.local" ];
        description = ''
          Extra authorities passed via `--trusted-host`. Required when browsing
          by hostname rather than the bind address.
        '';
      };

      lanInterface = lib.mkOption {
        type = lib.types.nullOr lib.types.nonEmptyStr;
        default = null;
        example = "eth0";
        description = ''
          Interface to scope the web firewall port to when bound to a
          non-loopback address. Null opens the port on all interfaces.
        '';
      };
    };
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = cfg.web.enable -> cfg.enable;
          message = "development'.dsh.web runs the dsh package; enable development'.dsh too.";
        }
        {
          assertion = cfg.web.enable -> cfg.web.port >= 1024;
          message = "development'.dsh.web.port must be 1024 or above; privileged ports would require lowering net.ipv4.ip_unprivileged_port_start for the whole system.";
        }
        {
          assertion = cfg.web.enable -> !(builtins.elem cfg.web.bind wildcardHosts);
          message = "development'.dsh.web.bind must be a concrete local address, not a wildcard.";
        }
      ];
    }

    (lib.mkIf cfg.enable {
      hm'.home.packages = [ dsh ];

      preservation'.user.directories = [
        {
          directory = ".dsh";
          mode = "0700";
        }
      ];
    })

    (lib.mkIf (cfg.enable && cfg.web.enable) {
      # 無人登入時於開機即啟動使用者服務。
      user'.linger = lib.mkDefault true;

      hm'.systemd.user.services.dsh-web = {
        Unit.Description = "dsh web GUI";

        Service = {
          Type = "simple";
          # 使用者管理員與系統的 network-online.target 不同步;等綁定位址實際出現再啟動。
          ExecStartPre = lib.optional webOnLan (
            lib.escapeShellArgs [
              waitForAddress
              cfg.web.bind
            ]
          );
          ExecStart = lib.escapeShellArgs (
            [
              (lib.getExe dsh)
              "--profile"
              "web"
              "--no-open"
              "--host"
              bindHost
              "--port"
              (toString cfg.web.port)
            ]
            ++ lib.concatMap (host: [
              "--trusted-host"
              host
            ]) cfg.web.trustedHosts
          );
          WorkingDirectory = "%h";
          Restart = "on-failure";
          RestartSec = 5;
          RestartSteps = 5;
          RestartMaxDelaySec = "1min";
          NoNewPrivileges = true;
          UMask = "0077";
          PrivateTmp = true;
          # 每次啟動產生新登入權杖,以 journalctl --user -u dsh-web -o cat 檢視;
          # API key 隨 ~/.dsh 持久化。
        };

        Install.WantedBy = [ "default.target" ];
      };

      networking.firewall = lib.mkIf webOnLan (
        if cfg.web.lanInterface != null then
          {
            interfaces.${cfg.web.lanInterface}.allowedTCPPorts = [ cfg.web.port ];
          }
        else
          {
            allowedTCPPorts = [ cfg.web.port ];
          }
      );
    })
  ];
}
