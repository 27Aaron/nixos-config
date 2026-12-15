{
  config,
  inputs,
  lib,
  vars,
  ...
}:
let
  cfg = config.hardware'.persistence;
  user = vars.username;
in
{
  imports = [
    inputs.preservation.nixosModules.preservation
  ];

  options = {
    hardware'.persistence = {
      enable = lib.mkEnableOption "Preservation for an ephemeral NixOS root";
    };

    # 各模組直接登記於此,由本模組在 persistence 啟用時統一轉送。
    preservation' = {
      os = {
        directories = lib.mkOption {
          type = lib.types.listOf lib.types.anything;
          default = [ ];
          description = "System directories preserved at /persistent when hardware'.persistence.enable is true.";
        };
        files = lib.mkOption {
          type = lib.types.listOf lib.types.anything;
          default = [ ];
          description = "System files preserved at /persistent when hardware'.persistence.enable is true.";
        };
      };

      user = {
        directories = lib.mkOption {
          type = lib.types.listOf lib.types.anything;
          default = [ ];
          description = "Primary user directories preserved at /persistent when hardware'.persistence.enable is true.";
        };
        files = lib.mkOption {
          type = lib.types.listOf lib.types.anything;
          default = [ ];
          description = "Primary user files preserved at /persistent when hardware'.persistence.enable is true.";
        };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    # 須於 initrd 掛載以提早提供 machine-id。
    fileSystems."/persistent".neededForBoot = true;

    preservation = {
      enable = true;
      preserveAt."/persistent" = {
        commonMountOptions = [
          "x-gdu.hide"
          "x-gvfs-hide"
        ];
        inherit (config.preservation'.os) directories files;
        users.${user} = {
          inherit (config.preservation'.user) directories files;
        };
      };
    };

    preservation'.os = {
      directories = [
        {
          directory = "/var/lib/nixos";
          inInitrd = true;
        }
        "/var/lib/lastlog"
        "/var/lib/systemd"
        {
          # DynamicUser 服務的 StateDirectory。
          directory = "/var/lib/private";
          mode = "0700";
        }
        {
          directory = "/var/lib/machines";
          mode = "0700";
        }
        {
          # 上游 var.conf 未指定擁有者,以 "-" 匹配避免 tmpfiles duplicate 告警。
          directory = "/var/log";
          user = "-";
          group = "-";
        }
        {
          # 置於持久卷避開根 tmpfs,比照 /tmp 加 nosuid、nodev。
          directory = "/var/tmp";
          mode = "1777";
          mountOptions = [
            "nosuid"
            "nodev"
          ];
        }
      ];

      files = [
        {
          file = "/etc/machine-id";
          inInitrd = true;
        }
      ];
    };

    # lastlog2 的 tmpfiles 規則與持久化的 /var/lib/lastlog 衝突;見 WA-010。
    environment.etc."tmpfiles.d/lastlog2-tmpfiles.conf".text = ''
      # Managed by Preservation.
    '';

    # 上游 tmp.conf 的 q 規則與 boot.tmp.cleanOnBoot/本模組的 D! 重複,
    # systemd-nspawn.conf 的 Q /var/lib/machines 與持久化目錄的 d 重複;見 WA-027。
    environment.etc."tmpfiles.d/tmp.conf" = lib.mkIf config.boot.tmp.cleanOnBoot {
      text = ''
        # Managed by NixOS boot-time cleanup.
      '';
    };
    environment.etc."tmpfiles.d/systemd-nspawn.conf".text = ''
      # Managed by NixOS modules; /var/lib/machines is created by preservation.
      R! /var/lib/machines/.#*
      R! /.#machine.*
      L? /run/systemd/io.systemd.NamespaceResource - - - - /run/host/io.systemd.NamespaceResource
      L? /run/systemd/io.systemd.MountFileSystem - - - - /run/host/io.systemd.MountFileSystem
    '';

    # 持久卷上的 /var/tmp 於開機清空(systemd 預設僅清 30 天前檔案)。
    systemd.tmpfiles.rules = [
      "D! /var/tmp 1777 root root"
    ];

    # bind mount 下 systemd-machine-id-commit 必然失敗,予以抑制。
    systemd.suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];
  };
}
