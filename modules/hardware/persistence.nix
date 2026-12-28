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
  withDefaultMode =
    key: mode:
    map (
      entry:
      if builtins.isString entry then
        {
          ${key} = entry;
          inherit mode;
        }
      else
        { inherit mode; } // entry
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
          description = "System directories preserved at /persistent (default mode 0700).";
        };
        files = lib.mkOption {
          type = entryListType;
          default = [ ];
          description = "System files preserved at /persistent (default mode 0600).";
        };
      };

      user = {
        directories = lib.mkOption {
          type = entryListType;
          default = [ ];
          description = "Primary user directories preserved at /persistent (default mode 0700).";
        };
        files = lib.mkOption {
          type = entryListType;
          default = [ ];
          description = "Primary user files preserved at /persistent (default mode 0600).";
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
        directories = withDefaultMode "directory" "0700" config.preservation'.os.directories;
        files = withDefaultMode "file" "0600" config.preservation'.os.files;
        users.${user} = {
          directories = withDefaultMode "directory" "0700" config.preservation'.user.directories;
          files = withDefaultMode "file" "0600" config.preservation'.user.files;
        };
      };
    };

    preservation'.os = {
      directories = [
        {
          directory = "/var/lib/nixos";
          inInitrd = true;
          mode = "0755";
        }
        {
          directory = "/var/lib/lastlog";
          mode = "0755";
        }
        {
          directory = "/var/lib/systemd";
          mode = "0755";
        }
        "/var/lib/private"
        {
          # 上游 var.conf 未指定属主，用 "-" 匹配避免 tmpfiles duplicate 告警。
          directory = "/var/log";
          user = "-";
          group = "-";
          mode = "0755";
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
          mode = "0644";
        }
      ];
    };

    environment.etc = {
      # lastlog2 的 tmpfiles 规则与持久化的 /var/lib/lastlog 冲突，见 WA-010。
      "tmpfiles.d/lastlog2-tmpfiles.conf".text = ''
        # Managed by Preservation.
      '';

      # 移除与 preservation 重复的 q /var/tmp，保留 q /tmp 定期清理，见 WA-027。
      "tmpfiles.d/tmp.conf".text = ''
        # /var/tmp is managed by preservation's /var/tmp rule.
        q /tmp 1777 root root 10d
      '';
    };

    systemd = {
      tmpfiles = {
        # 并入 preservation 生成的 /var/tmp d 规则以启用定期清理。
        settings.preservation."/var/tmp".d.age = "30d";

        # 用 R! 配合 glob 在开机清空内容，避免与 tmp.conf 的 q 规则或 preservation 的 d 规则冲突。
        rules = [
          "R! /tmp/{*,.[!.]*,..?*} - - - - -"
          "R! /var/tmp/{*,.[!.]*,..?*} - - - - -"
        ];
      };

      # machine-id 为 bind mount，commit 服务必然失败。
      suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];
    };
  };
}
