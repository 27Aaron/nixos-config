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

  # 不設 enableSessionWide:那會讓每個 Vulkan 程式都顯示疊加層;遊戲改以
  # `mangohud %command%` 個別開啟。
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
