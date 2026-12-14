{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.zram;
in
{
  options.services'.zram = {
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
    # 停用核心預設的 zswap,避免壓縮快取攔截 zram swap。
    # https://wiki.archlinux.org/title/Zram#Usage_as_swap
    boot = {
      kernelParams = [ "zswap.enabled=0" ];

      # 調優配方(Pop!_OS 同款):
      #   https://wiki.archlinux.org/title/Zram#Optimizing_swap_on_zram
      #   https://github.com/pop-os/default-settings/pull/163
      kernel.sysctl = {
        # 記憶體型 swap 隨機 IO 遠快於磁碟,可設 >100。
        "vm.swappiness" = lib.mkDefault 180;
        # 關閉 swap 預讀(對壓縮 swap 無益,實測 0 最佳)。
        "vm.page-cluster" = lib.mkDefault 0;
        # 降低回收卡頓尖峰並讓 kswapd 更平滑回收。
        "vm.watermark_boost_factor" = lib.mkDefault 0;
        "vm.watermark_scale_factor" = lib.mkDefault 125;
      };

      kernel.sysfs.module.zswap.parameters.enabled = false;
    };

    zramSwap = {
      enable = true;
      priority = lib.mkDefault 100;
      memoryPercent = cfg.memoryPercent;
      memoryMax = cfg.memoryMax;
    };
  };
}
