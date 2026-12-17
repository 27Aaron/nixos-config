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

    # 上游設為 0755,服務啟動時會重設目錄,須維持持久化宣告的 0700。
    systemd.services.NetworkManager.serviceConfig.StateDirectoryMode = lib.mkForce "0700";

    preservation'.os.directories = [
      {
        directory = "/etc/NetworkManager/system-connections";
        mode = "0700";
      }
      {
        directory = "/var/lib/NetworkManager";
        mode = "0700";
      }
    ];
  };
}
