{
  config,
  lib,
  pkgs,
  vars,
  ...
}:
let
  cfg = config.desktop'.trash;
  home = config.users.users.${vars.username}.home;
  hardening = import ../../../lib/systemd-hardening.nix { inherit lib; };
in
{
  options.desktop'.trash = {
    enable = lib.mkEnableOption "periodic purge of old trash items";

    retentionDays = lib.mkOption {
      type = lib.types.ints.positive;
      default = 30;
      description = "Delete trash items older than this many days.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.trash-cli ];

    # 家目錄回收桶在 tmpfs 上會隨重開機清空,但持久目錄的 .Trash-$uid 會持續累積且
    # 不顯示於檔案總管,故定期清理。
    systemd.services.trash-empty = {
      description = "Purge trash items older than ${toString cfg.retentionDays} days";

      # .Trash-$uid 位於 preservation bind mount 內(不排在 local-fs.target 之後),須同時等待兩者。
      after = [
        "local-fs.target"
      ]
      ++ lib.optional config.hardware'.persistence.enable "preservation.target";

      serviceConfig = hardening.mkDefaults hardening.service // {
        Type = "oneshot";
        User = vars.username;
        ExecStart = "${lib.getExe' pkgs.trash-cli "trash-empty"} ${toString cfg.retentionDays} -f";
        Environment = [
          "HOME=${home}"
          "XDG_DATA_HOME=${home}/.local/share"
        ];

        # trash-cli 會掃描各掛載點的 .Trash-$uid,需要 /proc/mounts 與使用者
        # 資料(含持久化與 /games 子磁碟區)的寫入權限;它不需要模組、裝置或網路。
        PrivateNetwork = true;
        ProtectHome = false;
        ProcSubset = "all";
        ReadWritePaths = [
          home
        ]
        ++ lib.optional config.hardware'.persistence.enable "/persistent"
        ++ lib.optional config.hardware'.disko.games.enable "/games";
        RemoveIPC = false;
        RestrictAddressFamilies = [ "AF_UNIX" ];
      };
    };

    systemd.timers.trash-empty = {
      description = "Timer for the trash retention purge";
      wantedBy = [ "timers.target" ];

      timerConfig = {
        OnCalendar = "daily";
        # 分散執行時間,避免同時喚醒磁碟。
        RandomizedDelaySec = "15min";
        Persistent = true;
      };
    };
  };
}
