{
  config,
  lib,
  ...
}:
let
  cfg = config.hardware'.ramdisk;

  enabledMounts = lib.filterAttrs (_: m: m.enable) cfg.mounts;

  mountModule =
    { name, ... }:
    {
      options = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to mount this tmpfs RAM disk.";
        };

        where = lib.mkOption {
          type = lib.types.nonEmptyStr;
          default = "/var/cache/ramdisk/${name}";
          defaultText = lib.literalExpression ''"/var/cache/ramdisk/''${name}"'';
          description = "Absolute mount point path for this RAM disk.";
        };

        size = lib.mkOption {
          type = lib.types.nonEmptyStr;
          example = "32G";
          description = "Maximum tmpfs size (e.g. \"16G\", \"50%\").";
        };

        owner = lib.mkOption {
          type = lib.types.nonEmptyStr;
          default = config.user'.name;
          defaultText = lib.literalExpression "config.user'.name";
          description = "Owner user of the mounted RAM disk root directory.";
        };

        group = lib.mkOption {
          type = lib.types.nonEmptyStr;
          default = config.user'.group;
          defaultText = lib.literalExpression "config.user'.group";
          description = "Owner group of the mounted RAM disk root directory.";
        };

        mode = lib.mkOption {
          type = lib.types.nonEmptyStr;
          default = "0700";
          description = "Permission mode of the mounted RAM disk root directory.";
        };

        exec = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Whether to allow executing binaries from this RAM disk (omits noexec).";
        };
      };
    };

  mkMount = name: mount: {
    description = "Volatile RAM disk (${name})";
    what = "tmpfs";
    inherit (mount) where;
    type = "tmpfs";
    # 同時設核心 mode 與 X-mount.*,避免掛載瞬間退回 tmpfs 預設 1777。
    options = lib.concatStringsSep "," (
      [
        "nosuid"
        "nodev"
        "size=${mount.size}"
        "mode=${mount.mode}"
        "X-mount.owner=${mount.owner}"
        "X-mount.group=${mount.group}"
        "X-mount.mode=${mount.mode}"
      ]
      ++ lib.optional (!mount.exec) "noexec"
    );
    # 預設依賴隱含 Before=local-fs.target,會與 tmpfiles、preservation 形成排序環。
    unitConfig.DefaultDependencies = false;
    after = [
      "systemd-tmpfiles-setup.service"
    ]
    ++ lib.optional config.hardware'.persistence.enable "preservation.target";
    conflicts = [ "umount.target" ];
    before = [
      "sysinit.target"
      "umount.target"
    ];
    wantedBy = [ "sysinit.target" ];
  };
in
{
  options.hardware'.ramdisk = {
    enable = lib.mkEnableOption "declared tmpfs RAM disks";

    mounts = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule mountModule);
      default = { };
      description = "Named tmpfs RAM disks managed via systemd mount units.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = lib.all (m: lib.hasPrefix "/" m.where) (lib.attrValues enabledMounts);
        message = "hardware'.ramdisk.mounts.*.where must be an absolute path.";
      }
      {
        assertion =
          let
            paths = lib.mapAttrsToList (_: m: m.where) enabledMounts;
          in
          builtins.length paths == builtins.length (lib.unique paths);
        message = "hardware'.ramdisk.mounts contains duplicate mount points.";
      }
    ];

    systemd.mounts = lib.mapAttrsToList mkMount enabledMounts;
  };
}
