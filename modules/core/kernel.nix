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
  options.core'.kernel.blockedModules = lib.mkOption {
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

  options.core'.kernel.extraParams = lib.mkOption {
    type = lib.types.listOf lib.types.str;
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

  config = {
    boot = {
      # 明確宣告,不依賴核心編譯選項或 systemd 的預設。
      kernel.sysctl =
        lib.mapAttrs (_: lib.mkDefault) (
          {
            "kernel.dmesg_restrict" = 1;
            # 不開 protectKernelImage 以保留休眠,但 kexec_load 與休眠無關可獨立停用。
            "kernel.kexec_load_disabled" = 1;
            "kernel.yama.ptrace_scope" = 1;
            "kernel.perf_event_paranoid" = 2;
            # 停用非特權 bpf();設 2 讓管理者不必重開機就能暫時改回。
            "kernel.unprivileged_bpf_disabled" = 2;
            # 1 只強化非特權程式的 JIT,不拖慢 root 載入的 eBPF。
            "net.core.bpf_jit_harden" = 1;
            # 拒收與停發 ICMP redirect,防範不可信網路上的路由劫持。
            "net.ipv4.conf.all.accept_redirects" = 0;
            "net.ipv4.conf.default.accept_redirects" = 0;
            "net.ipv4.conf.all.secure_redirects" = 0;
            "net.ipv4.conf.default.secure_redirects" = 0;
            "net.ipv4.conf.all.send_redirects" = 0;
            "net.ipv4.conf.default.send_redirects" = 0;
            "vm.unprivileged_userfaultfd" = 0;
            # 一般使用者曾藉此載入有漏洞的 n_hdlc。
            "dev.tty.ldisc_autoload" = 0;
            # symlinks/hardlinks 用 1;fifos/regular 用 2,連群組可寫的黏滯目錄也涵蓋。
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
          # nixpkgs 以 mkDefault(1000)設為 1;999 蓋過它且主機仍可直接覆寫。2 連 root 亦隱藏核心指標。
          "kernel.kptr_restrict" = lib.mkOverride 999 2;
        };

      # 這兩項未由 nixpkgs 的預設核心設定啟用;其餘 KSPP 參數已含在編譯設定。
      kernelParams = cfg.extraParams;

      # blacklist 只擋自動載入;install 改成 false,明確的 modprobe 也會失敗。
      blacklistedKernelModules = cfg.blockedModules;
      extraModprobeConfig = lib.concatMapStrings (
        module: "install ${module} ${pkgs.coreutils}/bin/false\n"
      ) cfg.blockedModules;
    };

    # 刻意排除:保留 user namespaces(Nix 建置沙箱需要)、不開 protectKernelImage(停用休眠)、不換 hardened 核心。
  };
}
