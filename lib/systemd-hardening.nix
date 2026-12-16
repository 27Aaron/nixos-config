{ lib }:
{
  # 改寫自 xddxdd 的 serviceHardenArgs
  # (github.com/xddxdd/nixos-config, nixos/minimal-modules/harden.nix)。
  # 給 systemd service 的共用沙箱;需要更多權限的 service 逐項覆寫。
  service = {
    AmbientCapabilities = [ "" ];
    CapabilityBoundingSet = [ "" ];
    LockPersonality = true;
    MemoryDenyWriteExecute = true;
    NoNewPrivileges = true;
    PrivateDevices = true;
    PrivateMounts = true;
    PrivateTmp = true;
    ProcSubset = "pid";
    ProtectClock = true;
    ProtectControlGroups = true;
    ProtectHome = true;
    ProtectHostname = true;
    ProtectKernelLogs = true;
    ProtectKernelModules = true;
    ProtectKernelTunables = true;
    ProtectProc = "invisible";
    ProtectSystem = "strict";
    # 對專用服務帳號安全;用於互動式登入帳號時須設為 false,避免單元結束清空使用者的 IPC。
    RemoveIPC = true;
    RestrictAddressFamilies = [
      "AF_UNIX"
      "AF_INET"
      "AF_INET6"
    ];
    RestrictNamespaces = true;
    RestrictRealtime = true;
    RestrictSUIDSGID = true;
    SystemCallArchitectures = "native";
    # 被拒絕的 syscall 回傳 EPERM,service 還不熟悉 preset 時不會直接被殺;
    # 穩定後再考慮改成 kill。
    SystemCallErrorNumber = "EPERM";
    SystemCallFilter = [
      "@system-service"
      "~@clock @cpu-emulation @debug @module @mount @obsolete @privileged @raw-io @reboot @resources @swap"
    ];
  };

  # 以 mkOptionDefault 套用,讓 nixpkgs module 或 service 自己的值優先。
  mkDefaults = lib.mapAttrs (_: lib.mkOptionDefault);
}
