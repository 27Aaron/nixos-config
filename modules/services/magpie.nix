{
  config,
  inputs,
  lib,
  pkgs,
  vars,
  ...
}:
let
  cfg = config.services'.magpie;
  hardening = import ../../lib/systemd-hardening.nix { inherit lib; };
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
  waitForAddress = import ../../lib/wait-for-address.nix { inherit lib pkgs; };
  # 萬用字元不綁定特定位址,不需等位址出現。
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
  # 無螢幕主機常駐服務版,勿與桌面版 desktop'.magpie 同時啟用。
  options.services'.magpie = {
    enable = lib.mkEnableOption "the magpie gateway as a systemd user service";

    package =
      lib.mkPackageOption inputs.magpie.packages.${pkgs.stdenv.hostPlatform.system} "magpie-cli"
        { };

    address = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "127.0.0.1:3425";
      description = "MAGPIE_ADDR. Null keeps the saved gateway address (default: 127.0.0.1:3425).";
    };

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
        assertion = !config.desktop'.magpie.enable;
        message = "services'.magpie and desktop'.magpie both run magpie; enable one of them.";
      }
      {
        assertion = cfg.address == null || lib.hasInfix ":" cfg.address;
        message = "services'.magpie.address must be host:port.";
      }
      {
        assertion = cfg.web.enable -> cfg.web.port >= 1024;
        message = "services'.magpie.web.port must be 1024 or above; privileged ports would require lowering net.ipv4.ip_unprivileged_port_start for the whole system.";
      }
    ];

    hm'.home.packages = [ cfg.package ];

    # 無人登入時於開機即啟動使用者服務。
    user'.linger = lib.mkDefault true;

    # MAGPIE_WEB_KEY 等機密由 sops 解密 magpie.env 注入,不進 store。
    sops.secrets."magpie/env" = {
      sopsFile = inputs.secrets + "/services/magpie.env";
      format = "dotenv";
      owner = config.users.users.${vars.username}.name;
      mode = "0400";
    };

    # 不依賴 sops 的 restartUnits:activation 與 systemd activation 模式對 inactive oneshot 的處理不同。
    systemd.paths.magpie-user-restart = {
      wantedBy = [ "paths.target" ];
      pathConfig.PathChanged = config.sops.secrets."magpie/env".path;
    };

    # path unit 僅在環境檔變更時觸發;不隨開機啟動,避免與使用者管理員搶先 restart。
    systemd.services.magpie-user-restart = {
      description = "Restart the magpie user service after its env file changes";
      script = ''
        export XDG_RUNTIME_DIR="/run/user/$(${lib.getExe' pkgs.coreutils "id"} -u)"
        ${lib.getExe' config.systemd.package "systemctl"} --user try-restart magpie.service ||
          echo "magpie-user-restart: user manager unavailable" >&2
      '';
      serviceConfig = hardening.mkDefaults hardening.service // {
        Type = "oneshot";
        User = config.users.users.${vars.username}.name;
        PrivateNetwork = true;
        RestrictAddressFamilies = [ "AF_UNIX" ];
        # 互動式使用者帳號須關閉 RemoveIPC,以免單元結束時清空其工作階段 IPC。
        RemoveIPC = false;
      };
    };

    hm'.systemd.user.services.magpie = {
      Unit.Description = "magpie gateway";

      Service = {
        Type = "simple";
        # 使用者管理員與系統的 network-online.target 不同步;等綁定位址實際出現再啟動。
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
        EnvironmentFile = [ config.sops.secrets."magpie/env".path ];
        Environment =
          lib.optional (cfg.address != null) "MAGPIE_ADDR=${cfg.address}"
          ++ lib.optional (cfg.publicUrl != null) "MAGPIE_PUBLIC_URL=${cfg.publicUrl}";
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
      {
        directory = ".local/state/magpie";
        mode = "0700";
      }
    ];
  };
}
