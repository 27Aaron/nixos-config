{
  config,
  inputs,
  lib,
  pkgs,
  vars,
  ...
}:
let
  cfg = config.development'.dsh;
  home = config.users.users.${vars.username}.home;
  hardening = import ../../../lib/systemd-hardening.nix { inherit lib; };

  dsh = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.dsh;

  # dsh 不接受萬用位址,--host 一律指定一個具體的本機 IP。
  webOnLan =
    !(builtins.elem cfg.web.bind [
      "127.0.0.1"
      "::1"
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
        type = lib.types.listOf lib.types.str;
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
      # linger 讓使用者服務在開機時即使沒人登入也能啟動。
      users.users.${vars.username}.linger = lib.mkDefault true;

      hm'.systemd.user.services.dsh-web = {
        Unit = {
          Description = "dsh web GUI";
          Wants = [ "network-online.target" ];
          After = [ "network-online.target" ];
        };

        Service = hardening.mkDefaults hardening.service // {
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
          # 每次啟動都會產生新的登入權杖並印在 `dsh web:` 那行;服務沒有終端機,
          # 要用 `journalctl --user -u dsh-web -o cat` 讀取。API 金鑰放在
          # ~/.dsh/.credentials.yaml,隨 .dsh 持久化,絕不寫進這份設定。

          # dsh 是 Node/V8:JIT 需要可寫可執行的記憶體,而且 Node 會讀
          # /proc/cpuinfo;只寫 ~/.dsh。
          MemoryDenyWriteExecute = false;
          ProcSubset = "all";
          ProtectHome = "read-only";
          ReadWritePaths = [ "${home}/.dsh" ];
          RemoveIPC = false;
        };

        Install.WantedBy = [ "default.target" ];
      };

      networking.firewall.allowedTCPPorts = lib.optional webOnLan cfg.web.port;

      boot.kernel.sysctl = lib.mkIf (webOnLan && cfg.web.port < 1024) {
        "net.ipv4.ip_unprivileged_port_start" = cfg.web.port;
      };
    })
  ];
}
