{
  config,
  inputs,
  lib,
  lib',
  pkgs,
  ...
}:
let
  cfg = config.services'.magpie;
  hardening = lib'.systemdHardening;
  isLoopback =
    host:
    lib.elem host [
      "localhost"
      "127.0.0.1"
      "::1"
      "[::1]"
    ]
    || lib.hasPrefix "127." host;
  webOnLan = cfg.web.enable && !(isLoopback cfg.web.bind);
  waitForAddress = lib'.mkWaitForAddress pkgs;
  needsAddressWait =
    webOnLan
    && !(lib.elem cfg.web.bind [
      ""
      "0.0.0.0"
      "::"
      "[::]"
    ]);
  webBindHost =
    if lib.hasInfix ":" cfg.web.bind && !lib.hasPrefix "[" cfg.web.bind then
      "[${cfg.web.bind}]"
    else
      cfg.web.bind;
in
{
  options.services'.magpie = {
    enable = lib.mkEnableOption "the magpie gateway as a systemd user service";

    package =
      lib.mkPackageOption inputs.magpie.packages.${pkgs.stdenv.hostPlatform.system} "magpie-cli"
        { };

    publicUrl = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "http://10.10.10.254:3430";
      description = "MAGPIE_PUBLIC_URL: externally reachable gateway address.";
    };

    web = {
      enable = lib.mkEnableOption "the browser UI from the same process (`magpie serve --web`)";

      bind = lib.mkOption {
        type = lib.types.str;
        default = "127.0.0.1";
        example = "10.10.10.254";
        description = "Address passed to `magpie serve --web`.";
      };

      port = lib.mkOption {
        type = lib.types.port;
        default = 3430;
        description = "Port passed to `magpie serve --web`.";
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

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.web.enable -> cfg.web.port >= 1024;
        message = "services'.magpie.web.port must be 1024 or above; privileged ports would require lowering net.ipv4.ip_unprivileged_port_start for the whole system.";
      }
    ];

    hm'.home.packages = [ cfg.package ];

    user'.linger = lib.mkDefault true;

    sops.secrets."magpie/env" = {
      sopsFile = inputs.secrets + "/services/magpie.env";
      format = "dotenv";
      owner = config.user'.name;
      mode = "0400";
    };

    # 以 path 單元觸發重啟:sops restartUnits 在不同啟用模式下對 inactive oneshot 行為不一致。
    systemd.paths.magpie-user-restart = {
      wantedBy = [ "paths.target" ];
      pathConfig.PathChanged = config.sops.secrets."magpie/env".path;
    };

    # 僅由上方 path 單元觸發(無 wantedBy),避免開機時與使用者管理員競態。
    systemd.services.magpie-user-restart = {
      description = "Restart the magpie user service after its env file changes";
      script = ''
        export XDG_RUNTIME_DIR="/run/user/$(${lib.getExe' pkgs.coreutils "id"} -u)"
        ${lib.getExe' config.systemd.package "systemctl"} --user try-restart magpie.service ||
          echo "magpie-user-restart: user manager unavailable" >&2
      '';
      serviceConfig = hardening.mkDefaults hardening.service // {
        Type = "oneshot";
        User = config.user'.name;
        PrivateNetwork = true;
        RestrictAddressFamilies = [ "AF_UNIX" ];
        # 互動式帳號須關閉 RemoveIPC,避免單元結束清空其 IPC。
        RemoveIPC = false;
      };
    };

    hm'.systemd.user.services.magpie = {
      Unit.Description = "magpie gateway";

      Service = {
        Type = "simple";
        # 使用者管理員無法依賴系統 network-online.target,改等綁定位址就緒。
        ExecStartPre = lib.optional needsAddressWait (
          lib.escapeShellArgs [
            waitForAddress
            cfg.web.bind
          ]
        );
        ExecStart = lib.escapeShellArgs (
          [
            (lib.getExe cfg.package)
            "serve"
          ]
          ++ lib.optional cfg.web.enable "--web=${webBindHost}:${toString cfg.web.port}"
        );
        Restart = "on-failure";
        RestartSec = 5;
        RestartSteps = 5;
        RestartMaxDelaySec = "1min";
        NoNewPrivileges = true;
        UMask = "0077";
        PrivateTmp = true;
        LockPersonality = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        SystemCallArchitectures = "native";
        EnvironmentFile = [ config.sops.secrets."magpie/env".path ];
        Environment = lib.optional (cfg.publicUrl != null) "MAGPIE_PUBLIC_URL=${cfg.publicUrl}";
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

    preservation'.user.directories = [
      {
        directory = ".config/magpie";
        mode = "0700";
      }
      {
        directory = ".cache/magpie";
        mode = "0700";
      }
    ];
  };
}
