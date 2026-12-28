{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.networkmanager;
in
{
  options.services'.networkmanager = {
    enable = lib.mkEnableOption "NetworkManager for network configuration";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.networking.useNetworkd;
        message = "services'.networkmanager conflicts with systemd-networkd (networking.useNetworkd).";
      }
    ];

    networking.networkmanager.enable = true;

    user'.extraGroups = [ "networkmanager" ];

    # 上游设 0755，启动时会重置目录权限。
    systemd.services.NetworkManager.serviceConfig.StateDirectoryMode = lib.mkForce "0700";

    preservation'.os.directories = [
      "/etc/NetworkManager/system-connections"
      "/var/lib/NetworkManager"
    ];
  };
}
