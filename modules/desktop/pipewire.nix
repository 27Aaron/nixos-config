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

    # 依最終服務狀態判斷,上游模組亦可能啟用。
    (lib.mkIf config.services.pipewire.enable {
      preservation'.user.directories = [
        {
          directory = ".config/pulse";
          mode = "0700";
        }
        {
          directory = ".local/state/wireplumber";
          mode = "0700";
        }
      ];
    })
  ];
}
