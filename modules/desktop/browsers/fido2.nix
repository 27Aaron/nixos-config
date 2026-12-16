{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.fido2;
in
{
  options.desktop'.fido2 = {
    enable = lib.mkEnableOption "FIDO2 hidraw filtering for sandboxed browsers";
  };

  config = lib.mkIf cfg.enable {
    # libfido2 的 udev 規則給 hidraw uaccess ACL,讓非 root 的瀏覽器能開裝置;
    # 規則使用 plugdev 群組。yubikey 模組已提供時不重複加入;空群組為 WA-011。
    services.udev.packages = lib.optional (!config.hardware'.yubikey.enable) pkgs.libfido2;
    users.groups.plugdev = lib.mkIf (!config.hardware'.yubikey.enable) { };

    # 目錄要在 udevd 之前存在,否則瀏覽器啟動時 bind 會失敗。
    systemd.tmpfiles.rules = [
      "d /dev/fido-hidraw 0755 root root -"
    ];

    # 只把 systemd fido_id 標記為 ID_FIDO_TOKEN=1 的 hidraw 節點硬連結進目錄;
    # 鍵盤、CCID 等其他介面不會進沙箱。hard link 共用 inode,logind 的 uaccess
    # ACL 仍然有效;拔除時一併刪除,避免同一個 minor 被重用時留下舊節點。
    services.udev.extraRules = ''
      ACTION=="add|change", SUBSYSTEM=="hidraw", ENV{ID_FIDO_TOKEN}=="1", RUN+="${pkgs.coreutils}/bin/ln -f /dev/%k /dev/fido-hidraw/%k"
      ACTION=="remove", SUBSYSTEM=="hidraw", RUN+="${pkgs.coreutils}/bin/rm -f /dev/fido-hidraw/%k"
    '';
  };
}
