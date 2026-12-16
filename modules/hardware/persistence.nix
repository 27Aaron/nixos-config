{
  config,
  inputs,
  lib,
  pkgs,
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

    environment.etc = {
      # lastlog2 的 tmpfiles 規則與持久化的 /var/lib/lastlog 衝突;見 WA-010。
      "tmpfiles.d/lastlog2-tmpfiles.conf".text = ''
        # Managed by Preservation.
      '';

      # 上游 tmp.conf 的 q /var/tmp 與 preservation 的 d 重複;保留 q /tmp 的定期清理,
      # /var/tmp 改由下方帶 Age 的規則清理。見 WA-027。
      "tmpfiles.d/tmp.conf".text = ''
        # /var/tmp is managed by preservation's /var/tmp rule.
        q /tmp 1777 root root 10d
      '';
      # 上游 systemd-nspawn.conf 的 Q /var/lib/machines 與 preservation 重複;
      # 動態過濾掉該條規則以追蹤其餘上游更新。見 WA-027。
      "tmpfiles.d/systemd-nspawn.conf".source = pkgs.runCommand "systemd-nspawn-tmpfiles.conf" { } ''
        ${pkgs.gnugrep}/bin/grep -Ev '^[[:space:]]*[qQdD][[:space:]]+/var/lib/machines([[:space:]]|$)' \
          "${config.systemd.package}/lib/tmpfiles.d/systemd-nspawn.conf" > "$out"
      '';
    };

    systemd = {
      # preservation 為 /var/tmp 產生 d 規則;補上 Age 讓 systemd-tmpfiles-clean 定期清理。
      tmpfiles = {
        settings.preservation."/var/tmp".d.age = "30d";

        # ! 規則在 --clean 會被略過,故開機以 R! 清空 /var/tmp(含隱藏項目),定期清理由 preservation 的 Age 負責;
        # R! 僅於 --boot 執行,不影響 switch。
        rules = [
          "R! /var/tmp/{*,.[!.]*,..?*} - - - - -"
        ];
      };

      # bind mount 下 systemd-machine-id-commit 必然失敗,予以抑制。
      suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];
    };
  };
}
