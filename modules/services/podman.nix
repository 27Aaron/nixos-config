{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.podman;

  pruneFlags = [
    "--all"
    "--filter=until=168h"
  ];

  # 先清空再設 OnCalendar,避免疊加在上游 daily 排程上。
  autoUpdateTimer = {
    wantedBy = [ "timers.target" ];
    timerConfig.OnCalendar = [
      ""
      "*-*-* 00/6:00:00"
    ];
  };
in
{
  options.services'.podman = {
    enable = lib.mkEnableOption "the Podman container engine";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.networking.nftables.enable;
        message = "services'.podman relies on networking.nftables to block external access to rootful published ports.";
      }
      {
        assertion =
          let
            iface = config.virtualisation.podman.defaultNetwork.settings.network_interface or null;
          in
          iface == null || lib.hasPrefix "podman" iface;
        message = "services'.podman drops DNAT traffic only on interfaces named podman*; keep the default network interface name or update networking.nftables.tables.podman-published.";
      }
      {
        assertion =
          !(
            config.hardware'.persistence.enable && config.virtualisation.podman.defaultNetwork.settings != { }
          );
        message = "services'.podman preserves /etc/containers/networks, which shadows virtualisation.podman.defaultNetwork.settings.";
      }
    ];

    virtualisation.podman = {
      enable = true;

      # 僅建指令別名,不開 /run/docker.sock 且不加入 podman 群組(連上 rootful socket 等同 root)。
      dockerCompat = true;

      # 以 root 執行,僅清理 rootful 儲存。
      autoPrune = {
        enable = true;
        flags = pruneFlags;
      };
    };

    virtualisation.containers = {
      # 固定 journald,避免上游回退到無大小上限的 k8s-file,並共用 journal 容量上限。
      containersConf.settings.containers.log_driver = "journald";

      # shortnames 只涵蓋常見官方映像;其餘 user/image 短名稱需要預設搜尋清單。
      registries.settings.unqualified-search-registries = [ "docker.io" ];
    };

    # 系統計時器僅更新 rootful 容器。
    systemd = {
      timers.podman-auto-update = autoUpdateTimer;

      user = {
        timers = {
          podman-auto-update = autoUpdateTimer;
          podman-prune.timerConfig = {
            Persistent = true;
            RandomizedDelaySec = 1800;
          };
        };

        services.podman-prune = {
          description = "Prune rootless Podman resources";
          # NixOS 服務預設 PATH 不含 setuid newuidmap。
          path = [ "/run/wrappers" ];
          serviceConfig = {
            Type = "oneshot";
            ExecStart = lib.concatStringsSep " " (
              [
                (lib.getExe config.virtualisation.podman.package)
                "system"
                "prune"
                "-f"
              ]
              ++ pruneFlags
            );
          };
          startAt = "weekly";
        };
      };
    };

    # rootful 容器發布埠經 DNAT 走 forward 鏈,繞過 input 防火牆;rootless 埠綁於主機,不受影響。
    # 規則以介面名 podman* 為準;自訂網路若不使用此前綴,須同步調整此表。
    networking.nftables.tables.podman-published = {
      family = "inet";
      content = ''
        chain forward {
          type filter hook forward priority filter; policy accept;
          ct status dnat oifname "podman*" iifname != "podman*" drop
        }
      '';
    };

    preservation'.os.directories = [
      {
        directory = "/var/lib/containers";
        mode = "0700";
      }
      # rootful 自訂網路(NixOS 僅於預設網路有自訂設定時管理此路徑)。
      "/etc/containers/networks"
    ];

    preservation'.user.directories = [
      {
        directory = ".local/share/containers";
        mode = "0700";
      }
      # rootless 自訂網路設定。
      {
        directory = ".config/containers/networks";
        mode = "0700";
      }
    ];
  };
}
