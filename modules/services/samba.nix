{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.samba;

  shareModule = lib.types.submodule {
    options = {
      path = lib.mkOption {
        type = lib.types.nonEmptyStr;
        example = "/home/aaron/WorkSpace";
        description = "Absolute filesystem path to export.";
      };

      readOnly = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether the share is exported read-only.";
      };

      browseable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether the share is visible in SMB browse lists.";
      };
    };
  };

  shareSettings = lib.mapAttrs (_: share: {
    inherit (share) path;
    "valid users" = config.user'.name;
    "guest ok" = "no";
    "browseable" = if share.browseable then "yes" else "no";
    "read only" = if share.readOnly then "yes" else "no";
    "create mask" = "0644";
    "directory mask" = "0755";
  }) cfg.shares;
in
{
  options.services'.samba = {
    enable = lib.mkEnableOption "Samba SMB3 file sharing daemon (smbd)";

    lanInterface = lib.mkOption {
      type = lib.types.nullOr lib.types.nonEmptyStr;
      default = null;
      example = "eth0";
      description = ''
        Interface to scope the TCP 445 firewall rule to. Null opens TCP 445 on
        all interfaces.
      '';
    };

    shares = lib.mkOption {
      type = lib.types.attrsOf shareModule;
      default = { };
      description = "SMB shares exported exclusively to the primary user.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.shares != { };
        message = "services'.samba.enable requires at least one entry in services'.samba.shares.";
      }
      {
        assertion = !(cfg.shares ? global);
        message = "services'.samba.shares cannot define a share named \"global\".";
      }
      {
        assertion = lib.all (share: lib.hasPrefix "/" share.path) (lib.attrValues cfg.shares);
        message = "Every services'.samba.shares.<name>.path must be an absolute path.";
      }
    ];

    services.samba = {
      enable = true;
      # 上游 openFirewall 会同时开放旧式 NetBIOS 端口（137-139），此处只放行 SMB3 的 TCP 445。
      openFirewall = false;
      nmbd.enable = false;
      winbindd.enable = false;

      settings = {
        global = {
          security = "user";
          "invalid users" = [ "root" ];
          "map to guest" = "never";
          "disable netbios" = "yes";
          "server smb transports" = "445";
          "server min protocol" = "SMB3";
          "server smb encrypt" = "required";
          # Avahi 禁用了用户服务发布（见 mdns 测试），关闭 mDNS 注册避免 smbd 反复报错。
          "multicast dns register" = "no";
          "load printers" = "no";
          "printing" = "bsd";
          "printcap name" = "/dev/null";
          "disable spoolss" = "yes";
          # 用 xattr 保存 macOS 资源分叉与元数据，避免在共享目录生成 ._* 文件。
          "vfs objects" = "catia fruit streams_xattr";
          "fruit:metadata" = "stream";
          "fruit:posix_rename" = "yes";
          "fruit:veto_appledouble" = "no";
          # 保留 POSIX 权限位，避免 macOS 挂载后把普通文件映射为 0755 导致 git 全量显示 mode change。
          "fruit:nfs_aces" = "yes";
          "fruit:wipe_intentionally_left_blank_rfork" = "yes";
          "fruit:delete_empty_adfiles" = "yes";
        };
      }
      // shareSettings;
    };

    networking.firewall =
      if cfg.lanInterface != null then
        {
          interfaces.${cfg.lanInterface}.allowedTCPPorts = [ 445 ];
        }
      else
        {
          allowedTCPPorts = [ 445 ];
        };

    # 上游 smbd 仅靠 tmpfiles 创建 /var/lib/samba/private；首次 live switch 时
    # preservation 挂载晚于 systemd-tmpfiles-resetup，导致挂载点内缺少该目录。
    systemd.services.samba-smbd.serviceConfig = {
      StateDirectory = "samba/private";
      StateDirectoryMode = "0700";
    };

    # 持久化整个 /var/lib/samba 以保留 passdb.tdb 与本机 SID，并配合上游 unit 的 RequiresMountsFor。
    preservation'.os.directories = [ "/var/lib/samba" ];
  };
}
