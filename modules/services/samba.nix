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
      # 上游 openFirewall 會一併開放舊式 NetBIOS 埠(137-139),此處僅開放 SMB3 使用的 TCP 445。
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
          # Avahi 停用使用者服務發布(見 mdns 測試),避免 smbd 啟動時重複記錄 mDNS 註冊失敗。
          "multicast dns register" = "no";
          "load printers" = "no";
          "printing" = "bsd";
          "printcap name" = "/dev/null";
          "disable spoolss" = "yes";
          # 以 xattr 儲存 macOS 資源分叉與中繼資料,避免在共用目錄產生 ._* 檔案。
          "vfs objects" = "catia fruit streams_xattr";
          "fruit:metadata" = "stream";
          "fruit:posix_rename" = "yes";
          "fruit:veto_appledouble" = "no";
          # 保留 POSIX 權限位回傳,避免 macOS 掛載後將一般檔案映射為 0755 造成 git 顯示全面 mode change。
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

    # 上游 smbd 僅靠 tmpfiles 建立 /var/lib/samba/private;首次 live switch 時
    # preservation 掛載晚於 systemd-tmpfiles-resetup,導致掛載點內缺少該目錄。
    systemd.services.samba-smbd.serviceConfig = {
      StateDirectory = "samba/private";
      StateDirectoryMode = "0700";
    };

    # 持久化整個 /var/lib/samba 以保留 passdb.tdb 與本機 SID,並配合上游 unit 的 RequiresMountsFor。
    preservation'.os.directories = [
      {
        directory = "/var/lib/samba";
        mode = "0700";
      }
    ];
  };
}
