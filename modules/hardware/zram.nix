{
  config,
  lib,
  ...
}:
let
  cfg = config.hardware'.zram;
in
{
  options.hardware'.zram = {
    enable = lib.mkEnableOption "compressed RAM swap with zram";

    memoryPercent = lib.mkOption {
      type = lib.types.ints.positive;
      default = 50;
      description = "zram swap upper bound, as a percentage of RAM.";
    };

    memoryMax = lib.mkOption {
      type = lib.types.nullOr lib.types.ints.positive;
      default = null;
      example = 16 * 1024 * 1024 * 1024;
      description = "zram swap upper bound in bytes; the smaller of this and memoryPercent wins.";
    };
  };

  config = lib.mkIf cfg.enable {
    boot = {
      # 停用 zswap 以免攔截 zram swap。
      kernelParams = [ "zswap.enabled=0" ];

      # 調優配方(Pop!_OS 同款):
      #   https://wiki.archlinux.org/title/Zram#Optimizing_swap_on_zram
      #   https://github.com/pop-os/default-settings/pull/163
      # 上游硬體模組可能以 mkDefault(1000)設值;999 蓋過它且主機仍可直接覆寫。
      kernel.sysctl = lib.mapAttrs (_: lib.mkOverride 999) {
        "vm.swappiness" = 180;
        "vm.page-cluster" = 0;
        "vm.watermark_boost_factor" = 0;
        "vm.watermark_scale_factor" = 125;
      };
    };

    zramSwap = {
      enable = true;
      priority = lib.mkDefault 100;
      inherit (cfg) memoryPercent memoryMax;
    };
  };
}
