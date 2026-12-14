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

  # dsh 不接受萬用字元位址,--host 一律指定單一具體的本機 IP。
  webOnLan =
    !(builtins.elem cfg.web.bind [
      "localhost"
      "127.0.0.1"
      "::1"
      "[::1]"
    ]);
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
          Address for `dsh --profile web --host`. dsh accepts one concrete local
          IP and rejects wildcards. A non-loopback address is served over plain
          HTTP, and the startup token is its only gate, so the network it is
          reachable from has to be trusted.
        '';
      };

      port = lib.mkOption {
        type = lib.types.port;
        default = 3080;
        description = "Port for `dsh --profile web --port`.";
      };

      trustedHosts = lib.mkOption {
        type = lib.types.listOf lib.types.nonEmptyStr;
        default = [ ];
        example = [ "selene.local" ];
        description = ''
          Extra authorities for `dsh --profile web --trusted-host`, one flag per
          entry. The Host/Origin fence accepts the bind address itself; browsing
          by hostname requires naming that hostname here.
        '';
      };
    };
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = !cfg.web.enable || cfg.enable;
          message = "development'.dsh.web runs the dsh package; enable development'.dsh too.";
        }
        {
          assertion =
            !cfg.web.enable
            || !(builtins.elem cfg.web.bind [
              ""
              "0.0.0.0"
              "::"
              "[::]"
            ]);
          message = "development'.dsh.web.bind must be a concrete local address, not a wildcard.";
        }
      ];
    }

    (lib.mkIf cfg.enable {
      hm'.home.packages = [ dsh ];

      preservation'.user.directories = lib.mkIf config.hardware'.persistence.enable [
        {
          directory = ".dsh";
          mode = "0700";
        }
      ];
    })

    (lib.mkIf (cfg.enable && cfg.web.enable) {
      # 使用者服務要在沒有人登入時於開機就啟動。
      user'.linger = lib.mkDefault true;

      hm'.systemd.user.services.dsh-web = {
        Unit.Description = "dsh web GUI";

        Service = {
          Type = "simple";
          ExecStart = lib.escapeShellArgs (
            [
              (lib.getExe dsh)
              "--profile"
              "web"
              "--no-open"
              "--host"
              cfg.web.bind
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
          NoNewPrivileges = true;
          UMask = "0077";
          # 每次啟動都會產生新的登入權杖並印在 `dsh web:` 行;服務沒有終端,
          # 用 `journalctl --user -u dsh-web -o cat` 檢視。API 金鑰留在
          # ~/.dsh/.credentials.yaml,隨 .dsh 持久化,絕不放進這份設定。
        };

        Install.WantedBy = [ "default.target" ];
      };

      networking.firewall.allowedTCPPorts = lib.optional webOnLan cfg.web.port;

      boot.kernel.sysctl = lib.mkIf (cfg.web.port < 1024) {
        "net.ipv4.ip_unprivileged_port_start" = lib.mkDefault cfg.web.port;
      };
    })
  ];
}
