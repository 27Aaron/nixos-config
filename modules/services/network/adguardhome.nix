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
        Web UI port. Passed via `--web-addr 0.0.0.0:<port>` (overriding the
        config file) and opened in the firewall. Pick all interfaces and this
        port in the first-run wizard.
      '';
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
    ];

    # 首次設定(http://<位址>:<webPort>/):
    # - settings 須保持 null,否則先生成 yaml 會跳過精靈並以空 users 無驗證啟動。
    # - --web-addr 綁 0.0.0.0:webPort 覆蓋預設 3000 埠以符合防火牆。
    # - 精靈設定:網頁與 DNS 皆選「所有介面」(選特定介面會撞埠失敗)、埠 webPort / 53、
    #   上游 127.0.0.1:5335(mosdns)、bootstrap 223.5.5.5、過濾器 https://anti-AD.net/easylist.txt、快取預設。
    # - 不另登記持久化:DynamicUser 狀態在 /var/lib/private/AdGuardHome(已涵蓋),再 bind mount 會觸發 EXDEV。
    services.adguardhome = {
      enable = true;
      extraArgs = [
        "--web-addr"
        "0.0.0.0:${toString cfg.webPort}"
      ];
    };

    systemd.services.adguardhome = lib.mkIf config.services'.mosdns.enable {
      after = [ "mosdns.service" ];
      wants = [ "mosdns.service" ];
    };

    # 網頁 UI 不限來源,信任區網。
    networking.firewall = {
      allowedTCPPorts = [
        53
        cfg.webPort
      ];
      allowedUDPPorts = [ 53 ];
    };
  };
}
