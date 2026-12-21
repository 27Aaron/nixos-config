{
  config,
  lib,
  lib',
  pkgs,
  ...
}:
let
  cfg = config.services'.code-server;
  isLoopback =
    host:
    lib.elem host [
      "localhost"
      "127.0.0.1"
      "::1"
      "[::1]"
    ]
    || lib.hasPrefix "127." host;
  onLan = !(isLoopback cfg.bind);
  waitForAddress = lib'.mkWaitForAddress pkgs;
  needsAddressWait =
    onLan
    && !(lib.elem cfg.bind [
      ""
      "0.0.0.0"
      "::"
      "[::]"
    ]);
  bindHost =
    if lib.hasInfix ":" cfg.bind && !lib.hasPrefix "[" cfg.bind then "[${cfg.bind}]" else cfg.bind;
in
{
  options.services'.code-server = {
    enable = lib.mkEnableOption "code-server web IDE as a systemd user service";

    package = lib.mkPackageOption pkgs "code-server" { };

    bind = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      example = "::";
      description = "Address passed to code-server's `--bind-addr`.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "Port passed to code-server's `--bind-addr`.";
    };

    lanInterface = lib.mkOption {
      type = lib.types.nullOr lib.types.nonEmptyStr;
      default = null;
      example = "eth0";
      description = ''
        Interface to scope the firewall port to when bound to a non-loopback
        address. Null opens the port on all interfaces.
      '';
    };

    auth = lib.mkOption {
      type = lib.types.enum [
        "password"
        "none"
      ];
      default = "password";
      description = ''
        Authentication mode passed to code-server (`--auth`). Non-loopback
        bindings require password authentication.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.port >= 1024;
        message = "services'.code-server.port must be 1024 or above; privileged ports would require lowering net.ipv4.ip_unprivileged_port_start for the whole system.";
      }
      {
        assertion = onLan -> cfg.auth == "password";
        message = "services'.code-server requires auth = \"password\" when bound to a non-loopback address.";
      }
    ];

    hm'.home.packages = [ cfg.package ];

    user'.linger = lib.mkDefault true;

    # 以使用者服務執行以繼承開發環境(PATH、sccache、direnv),避免上游系統服務將密碼雜湊寫入 /nix/store。
    hm'.systemd.user.services.code-server = {
      Unit.Description = "code-server web IDE";

      Service = {
        Type = "simple";
        # 使用者管理員無法依賴系統 network-online.target,改等綁定位址就緒。
        ExecStartPre = lib.optional needsAddressWait (
          lib.escapeShellArgs [
            waitForAddress
            cfg.bind
          ]
        );
        ExecStart = lib.escapeShellArgs [
          (lib.getExe cfg.package)
          "--auth=${cfg.auth}"
          "--bind-addr=${bindHost}:${toString cfg.port}"
          "--disable-telemetry"
          "--disable-update-check"
          "--disable-getting-started-override"
        ];
        Restart = "on-failure";
        RestartSec = 5;
        RestartSteps = 5;
        RestartMaxDelaySec = "1min";
        NoNewPrivileges = true;
        # 確保首次啟動自動產生的 config.yaml(含密碼)權限為 0600。
        UMask = "0077";
        LockPersonality = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        SystemCallArchitectures = "native";
      };

      Install.WantedBy = [ "default.target" ];
    };

    networking.firewall = lib.mkIf onLan (
      if cfg.lanInterface != null then
        {
          interfaces.${cfg.lanInterface}.allowedTCPPorts = [ cfg.port ];
        }
      else
        {
          allowedTCPPorts = [ cfg.port ];
        }
    );

    preservation'.user.directories = [
      {
        directory = ".config/code-server";
        mode = "0700";
      }
      {
        directory = ".local/share/code-server";
        mode = "0700";
      }
    ];
  };
}
