{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.hardware'.amdgpu;
in
{
  options.hardware'.amdgpu = {
    enable = lib.mkEnableOption "AMD GPU support";
  };

  config = lib.mkIf cfg.enable {
    hardware.graphics = {
      enable = true;

      # 以 Rusticl 提供 OpenCL(GFX9+),避免引入 ROCm。
      extraPackages = [ pkgs.mesa.opencl ];
    };

    environment = {
      sessionVariables.RUSTICL_ENABLE = "radeonsi";

      systemPackages = [
        pkgs.amdgpu_top
        pkgs.clinfo
        pkgs.libva-utils
        pkgs.mesa-demos
        pkgs.nvtop
        pkgs.pciutils
        pkgs.vulkan-tools
      ];
    };

    # 保留 Mesa/RADV shader 快取,免去重開機後重新編譯。
    preservation'.user.directories = [
      ".cache/mesa_shader_cache"
      ".cache/radv_builtin_shaders"
    ];
  };
}
