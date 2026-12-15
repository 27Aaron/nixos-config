{
  config,
  lib,
  pkgs,
  ...
}:
let
  kmod = "${pkgs.kmod}/bin";
  hardening = import ../../lib/systemd-hardening.nix { inherit lib; };

  sleepTargets = [
    "suspend.target"
    "hibernate.target"
    "hybrid-sleep.target"
    "suspend-then-hibernate.target"
  ];

  # EC 位址與位元取自上游 uniwill-acpi.c:0x78c,bit 1 為 KBD_POWER_OFF、
  # bit 4 為 KBD_APPLY、bit 7:5 為亮度,其餘位元保留原值。見 WA-024。
  backlightOff = pkgs.writeShellScript "keyboard-backlight-off" ''
    set -eu
    ${kmod}/modprobe acpi_call
    trap '${kmod}/rmmod acpi_call' EXIT

    call() {
      echo "$1" > /proc/acpi/call
      tr -d '\0' < /proc/acpi/call
    }

    status=$(call '\_SB.INOU.ECRR 0x78c')
    case "$status" in
      0x[0-9a-f] | 0x[0-9a-f][0-9a-f]) ;;
      *)
        echo "keyboard backlight: unexpected EC status: $status" >&2
        exit 1
        ;;
    esac
    call "\_SB.INOU.ECRW 0x78c $(printf '0x%x' $(((status & ~0xf2) | 0x12)))" > /dev/null
  '';
in
{
  # 僅於執行期間載入:acpi_call 允許 root 呼叫任意 ACPI 方法。
  boot.extraModulePackages = [ config.boot.kernelPackages.acpi_call ];

  # EC 每次上電(含休眠恢復)皆開啟背光;排在睡眠 target 之後於恢復時執行。
  systemd.services.keyboard-backlight-off = {
    description = "Turn off the keyboard backlight";
    wantedBy = [ "multi-user.target" ] ++ sleepTargets;
    after = sleepTargets;
    serviceConfig = hardening.mkDefaults hardening.service // {
      Type = "oneshot";
      ExecStart = backlightOff;

      # 這個服務要 modprobe/rmmod acpi_call 並寫入 /proc/acpi/call;保留
      # CAP_SYS_MODULE、module syscall 與可寫的 /proc/acpi,其餘照 preset
      # 收緊。systemd 的 ProtectKernelTunables 會把 /proc/acpi 改唯讀。
      ProtectKernelModules = false;
      ProtectKernelTunables = false;
      ProcSubset = "all";
      CapabilityBoundingSet = [ "CAP_SYS_MODULE" ];
      RestrictAddressFamilies = [ "AF_UNIX" ];
      SystemCallFilter = [
        "@system-service"
        "@module"
        "~@clock @cpu-emulation @debug @mount @obsolete @privileged @raw-io @reboot @swap"
      ];
    };
  };
}
