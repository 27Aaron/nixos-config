{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.core'.kernel;
in
{
  options.core'.kernel = {
    blockedModules = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "esp4"
        "esp6"
        "rxrpc"
        "sctp"
        "rds"
        "tipc"
      ];
      description = ''
        Kernel modules blocked from loading, even via explicit modprobe.
        Defaults cover rarely used protocols with privilege-escalation history
        (IPsec ESP and RxRPC: CVE-2026-43284, CVE-2026-43500; SCTP, RDS, TIPC).
        Remove entries on hosts that need them (e.g. ESP for strongSwan).
      '';
    };

    extraParams = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      # 未由 nixpkgs 預設核心編譯設定啟用的 KSPP 參數。
      default = [
        "slab_nomerge"
        "page_alloc.shuffle=1"
      ];
      description = ''
        Extra kernel command line parameters for the hardening baseline.
        Set to [] on hosts that need the default slab merging or page
        allocator behavior.
      '';
    };
  };

  config = {
    boot = {
      # 明確宣告以避免隨核心或 systemd 預設值漂移。
      kernel.sysctl =
        lib.mapAttrs (_: lib.mkDefault) (
          {
            "kernel.dmesg_restrict" = 1;
            "kernel.kexec_load_disabled" = 1;
            "kernel.yama.ptrace_scope" = 1;
            "kernel.perf_event_paranoid" = 2;
            # 設為 2 讓管理者無須重開機即可暫時調整。
            "kernel.unprivileged_bpf_disabled" = 2;
            # 設為 1 僅強化非特權 JIT,避免拖慢 root 載入的 eBPF。
            "net.core.bpf_jit_harden" = 1;
            "net.ipv4.conf.all.accept_redirects" = 0;
            "net.ipv4.conf.default.accept_redirects" = 0;
            "net.ipv4.conf.all.secure_redirects" = 0;
            "net.ipv4.conf.default.secure_redirects" = 0;
            "net.ipv4.conf.all.send_redirects" = 0;
            "net.ipv4.conf.default.send_redirects" = 0;
            "vm.unprivileged_userfaultfd" = 0;
            "dev.tty.ldisc_autoload" = 0;
            "fs.protected_symlinks" = 1;
            "fs.protected_hardlinks" = 1;
            "fs.protected_fifos" = 2;
            "fs.protected_regular" = 2;
          }
          // lib.optionalAttrs config.networking.enableIPv6 {
            "net.ipv6.conf.all.accept_redirects" = 0;
            "net.ipv6.conf.default.accept_redirects" = 0;
          }
        )
        // {
          # nixpkgs 以 mkDefault(1000)設為 1;999 蓋過它且主機仍可直接覆寫。
          "kernel.kptr_restrict" = lib.mkOverride 999 2;
        };

      kernelParams = cfg.extraParams;

      # blacklist 僅擋自動載入;搭配 install false 一併阻擋明確 modprobe。
      blacklistedKernelModules = cfg.blockedModules;
      extraModprobeConfig = lib.concatMapStringsSep "\n" (
        module: "install ${module} ${lib.getExe' pkgs.coreutils "false"}"
      ) cfg.blockedModules;
    };
  };
}
