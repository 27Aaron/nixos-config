{
  config,
  lib,
  ...
}:
let
  cfg = config.services'.adguardhome;
in
{
  options.services'.adguardhome = {
    enable = lib.mkEnableOption "AdGuard Home as the LAN-facing DNS server, forwarding to mosdns";

    webPort = lib.mkOption {
      type = lib.types.port;
      default = 3000;
      description = ''
        Web UI port. Passed via `--web-addr` (`[::]:<port>` when IPv6 is
        enabled, `0.0.0.0:<port>` otherwise; overrides the config file) and
        opened in the firewall. Select all interfaces and this port in the
        first-run wizard.
      '';
    };

    lanInterface = lib.mkOption {
      type = lib.types.str;
      default = "eth0";
      description = "LAN interface on which DNS and the web UI are opened.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.services.resolved.enable;
        message = "services'.adguardhome listens on port 53 and conflicts with systemd-resolved.";
      }
      {
        assertion = cfg.webPort != 53;
        message = "services'.adguardhome.webPort cannot be 53 (reserved for DNS).";
      }
      {
        assertion = config.services'.mosdns.enable -> config.services'.mosdns.port == 5335;
        message = "AdGuard Home's wizard upstream is 127.0.0.1:5335; keep services'.mosdns.port at 5335 or update the stored upstream.";
      }
    ];

    # 首次設定(http://<位址>:<webPort>/):
    # - settings 須保持 null,否則先生成 yaml 會跳過精靈並以空 users 無驗證啟動。
    # - --web-addr 綁 0.0.0.0:webPort 覆蓋預設 3000 埠以符合防火牆。
    # - 精靈設定:網頁選「所有介面」以配合 --web-addr,DNS 選區網位址;埠 webPort / 53、
    #   上游 127.0.0.1:5335(mosdns)、bootstrap 223.5.5.5、過濾器 https://anti-AD.net/easylist.txt、快取預設。
    # - 不另登記持久化:DynamicUser 狀態在 /var/lib/private/AdGuardHome(已涵蓋),再 bind mount 會觸發 EXDEV。
    services.adguardhome = {
      enable = true;
      extraArgs = [
        "--web-addr"
        "${if config.networking.enableIPv6 then "[::]" else "0.0.0.0"}:${toString cfg.webPort}"
      ];
    };

    systemd.services.adguardhome = lib.mkIf config.services'.mosdns.enable {
      after = [ "mosdns.service" ];
      wants = [ "mosdns.service" ];
    };

    # 只對區網介面開放 DNS 與網頁 UI。
    networking.firewall.interfaces.${cfg.lanInterface} = {
      allowedTCPPorts = [
        53
        cfg.webPort
      ];
      allowedUDPPorts = [ 53 ];
    };
  };
}
