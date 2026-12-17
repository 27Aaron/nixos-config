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
  entryListType = lib.types.listOf (
    lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything)
  );
in
{
  imports = [
    inputs.preservation.nixosModules.preservation
  ];

  options = {
    hardware'.persistence.enable = lib.mkEnableOption "Preservation for an ephemeral NixOS root";

    preservation' = {
      os = {
        directories = lib.mkOption {
          type = entryListType;
          default = [ ];
          description = "System directories preserved at /persistent when hardware'.persistence.enable is true.";
        };
        files = lib.mkOption {
          type = entryListType;
          default = [ ];
          description = "System files preserved at /persistent when hardware'.persistence.enable is true.";
        };
      };

      user = {
        directories = lib.mkOption {
          type = entryListType;
          default = [ ];
          description = "Primary user directories preserved at /persistent when hardware'.persistence.enable is true.";
        };
        files = lib.mkOption {
          type = entryListType;
          default = [ ];
          description = "Primary user files preserved at /persistent when hardware'.persistence.enable is true.";
        };
      };
    };
  };

  config = lib.mkIf cfg.enable {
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
          directory = "/var/lib/private";
          mode = "0700";
        }
        {
          # 上游 var.conf 未指定擁有者,以 "-" 匹配避免 tmpfiles duplicate 告警。
          directory = "/var/log";
          user = "-";
          group = "-";
        }
        {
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

      # 移除與 preservation 重複的 q /var/tmp,保留 q /tmp 定期清理;見 WA-027。
      "tmpfiles.d/tmp.conf".text = ''
        # /var/tmp is managed by preservation's /var/tmp rule.
        q /tmp 1777 root root 10d
      '';
    };

    systemd = {
      tmpfiles = {
        # 併入 preservation 產生的 /var/tmp d 規則以啟用定期清理。
        settings.preservation."/var/tmp".d.age = "30d";

        # 以 R! 搭配 glob 於開機清空內容,避免與上方 preservation 的 d 規則衝突。
        rules = [
          "R! /var/tmp/{*,.[!.]*,..?*} - - - - -"
        ];
      };

      # machine-id 為 bind mount,commit 服務必然失敗。
      suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];
    };
  };
}
