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
