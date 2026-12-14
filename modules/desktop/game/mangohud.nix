{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.mangohud;
in
{
  options.desktop'.mangohud = {
    enable = lib.mkEnableOption "the MangoHud performance overlay";

    fontSize = lib.mkOption {
      type = lib.types.ints.positive;
      default = 24;
      description = "Overlay font size in pixels.";
    };
  };

  # 不開 enableSessionWide(會套用至所有 Vulkan 程式),改於遊戲啟動參數加 mangohud %command%。
  config = lib.mkIf cfg.enable {
    hm'.programs.mangohud = {
      enable = true;
      settings = {
        position = "top-left";
        font_size = cfg.fontSize;
        fps = true;
        frametime = true;
        frame_timing = true;
        gpu_stats = true;
        gpu_temp = true;
        cpu_stats = true;
        cpu_temp = true;
        ram = true;
        vram = true;
        battery = true;
        toggle_hud = "Shift_R+F12";
      };
    };
  };
}
