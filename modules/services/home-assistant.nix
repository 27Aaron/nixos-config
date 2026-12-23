{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.home-assistant;
in
{
  options.services'.home-assistant = {
    enable = lib.mkEnableOption "Home Assistant for local smart home automation";

    port = lib.mkOption {
      type = lib.types.port;
      default = 8123;
      description = "Web UI and API listening port opened in the firewall.";
    };

    lanInterface = lib.mkOption {
      type = lib.types.nullOr lib.types.nonEmptyStr;
      default = null;
      example = "eth0";
      description = "Interface to scope the Home Assistant firewall port to; null opens it on all interfaces.";
    };

    trustedProxies = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [
        "127.0.0.1"
        "::1"
      ];
      description = "Reverse proxy IP addresses or CIDRs trusted for X-Forwarded-For headers.";
    };

    extraComponents = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Additional Home Assistant integration domains bundled into the Python environment.";
    };

    customComponents = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "Custom Home Assistant component packages installed into custom_components/.";
    };

    extraPackages = lib.mkOption {
      type = lib.types.functionTo (lib.types.listOf lib.types.package);
      default = _: [ ];
      description = "Additional Python packages injected into Home Assistant's environment.";
    };

    recorder = {
      commitInterval = lib.mkOption {
        type = lib.types.ints.positive;
        default = 30;
        description = "SQLite recorder commit interval in seconds (higher values reduce flash wear).";
      };

      purgeKeepDays = lib.mkOption {
        type = lib.types.ints.positive;
        default = 7;
        description = "Number of days of recorder history to keep before auto-purging.";
      };

      exclude = lib.mkOption {
        type = lib.types.attrsOf (lib.types.listOf lib.types.str);
        default = { };
        example = {
          domains = [ "updater" ];
          entity_globs = [ "sensor.*_uptime" ];
        };
        description = "Optional recorder.exclude rules to filter high-frequency entities from SQLite.";
      };
    };

    extraConfig = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
      description = "Extra attributes recursively merged into services.home-assistant.config.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.port >= 1024;
        message = "services'.home-assistant.port must be 1024 or above so home-assistant stays unprivileged.";
      }
    ];

    services.home-assistant = {
      enable = true;
      inherit (cfg) customComponents extraPackages;

      extraComponents = lib.unique (
        [
          "default_config"
          "esphome"
          "isal"
          "met"
          "radio_browser"
        ]
        ++ lib.optionals config.hardware'.bluetooth.enable [
          "bluetooth"
          "bthome"
          "xiaomi_ble"
        ]
        ++ cfg.extraComponents
      );

      config = lib.recursiveUpdate {
        default_config = { };

        homeassistant = {
          time_zone = config.time.timeZone;
          unit_system = "metric";
        };

        # 保留網頁介面可寫入的自動化、腳本與場景設定檔。
        "automation ui" = "!include automations.yaml";
        "script ui" = "!include scripts.yaml";
        "scene ui" = "!include scenes.yaml";

        http = {
          server_port = cfg.port;
          ip_ban_enabled = true;
          login_attempts_threshold = 5;
        }
        // lib.optionalAttrs (cfg.trustedProxies != [ ]) {
          use_x_forwarded_for = true;
          trusted_proxies = cfg.trustedProxies;
        };

        # 預設每秒提交對小型 eMMC 寫入負擔大,放寬週期並啟用自動清理與重整。
        recorder = {
          commit_interval = cfg.recorder.commitInterval;
          purge_keep_days = cfg.recorder.purgeKeepDays;
          auto_purge = true;
          auto_repack = true;
        }
        // lib.optionalAttrs (cfg.recorder.exclude != { }) {
          inherit (cfg.recorder) exclude;
        };

        logger.default = "warning";
      } cfg.extraConfig;
    };

    networking.firewall =
      if cfg.lanInterface != null then
        {
          interfaces.${cfg.lanInterface}.allowedTCPPorts = [ cfg.port ];
        }
      else
        {
          allowedTCPPorts = [ cfg.port ];
        };

    preservation'.os.directories = [
      {
        directory = "/var/lib/hass";
        user = "hass";
        group = "hass";
        mode = "0700";
      }
    ];

    # Btrfs 上關閉 /var/lib/hass 的 CoW,避免 SQLite 隨機頁覆寫造成碎片與寫放大。
    # 預先建立空白 YAML,讓網頁介面首次儲存自動化、腳本與場景時不因缺檔報錯。
    systemd.tmpfiles.rules = [
      "h /var/lib/hass - - - - +C"
      "f /var/lib/hass/automations.yaml 0600 hass hass - []\\n"
      "f /var/lib/hass/scripts.yaml 0600 hass hass - {}\\n"
      "f /var/lib/hass/scenes.yaml 0600 hass hass - []\\n"
    ];
  };
}
