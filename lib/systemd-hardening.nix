{ lib }:
{
  # 改寫自 xddxdd 的 serviceHardenArgs
  # (github.com/xddxdd/nixos-config, nixos/minimal-modules/harden.nix)。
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
    # 用於互動式帳號時須設為 false,避免單元結束清空其 IPC。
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
    # 回傳 EPERM,避免未知 syscall 以 SIGSYS 直接終止服務。
    SystemCallErrorNumber = "EPERM";
    SystemCallFilter = [
      "@system-service"
      "~@clock @cpu-emulation @debug @module @mount @obsolete @privileged @raw-io @reboot @resources @swap"
    ];
  };

  mkDefaults = lib.mapAttrs (_: lib.mkOptionDefault);
}
