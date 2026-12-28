{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.pipewire;
in
{
  options.desktop'.pipewire = {
    enable = lib.mkEnableOption "PipeWire audio stack";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      services.pipewire = {
        enable = true;
        alsa.enable = true;
        pulse.enable = true;
        wireplumber.enable = true;
      };

      security.rtkit.enable = true;
    })

    # 上游模块也可能启用，按最终状态判断。
    (lib.mkIf config.services.pipewire.enable {
      preservation'.user.directories = [
        ".config/pulse"
        ".local/state/wireplumber"
      ];
    })
  ];
}
