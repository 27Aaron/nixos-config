{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.node-exporter;
in
{
  options.services'.node-exporter = {
    enable = lib.mkEnableOption "Prometheus node_exporter host metrics";

    port = lib.mkOption {
      type = lib.types.port;
      default = 9100;
      description = ''
        Listening port for node_exporter. The exporter listens on all
        interfaces; the firewall admits this port only on tailscale0 so metrics
        stay restricted to the tailnet.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.services'.tailscale.enable;
        message = "services'.node-exporter only opens its port on tailscale0; enable services'.tailscale.";
      }
    ];

    services.prometheus.exporters.node = {
      enable = true;
      inherit (cfg) port;
      openFirewall = false;
      enabledCollectors = [
        "processes"
        "systemd"
      ];
    };

    networking.firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts = [
      cfg.port
    ];
  };
}
