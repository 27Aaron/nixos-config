{
  config,
  lib,
  ...
}:
let
  cfg = config.hardware'.bluetooth;
in
{
  options.hardware'.bluetooth = {
    enable = lib.mkEnableOption "Bluetooth support";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      hardware.bluetooth.enable = true;
    })

    # 上游模块也可能启用，按最终状态判断。
    (lib.mkIf config.hardware.bluetooth.enable {
      preservation'.os.directories = [ "/var/lib/bluetooth" ];

      # 防止上游或软件包 unit 以 0755 重置持久化目录。
      systemd.services.bluetooth.serviceConfig.StateDirectoryMode = lib.mkForce "0700";
    })
  ];
}
