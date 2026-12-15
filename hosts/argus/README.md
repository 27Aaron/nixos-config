# Argus

Proxmox 上的 NixOS 虛擬機，擔任區網 DNS 伺服器：AdGuard Home 在區網監聽 53 埠，過濾廣告後轉送本機 mosdns 做中國／國外分流；國外查詢走 Google 與 Cloudflare DoH（經 OPNsense 分流至 Charon）。DNS 返回真實 IP，OPNsense 依目的 IP 分流，國內直連、國外走 mihomo。

## 硬體

| 元件 | 規格 |
|---|---|
| 平臺 | Proxmox VE 虛擬機（QEMU/KVM） |
| 記憶體 | 1 GB |
| 磁碟 | `/dev/sda`（SATA，不加密） |
| 網路 | `eth0` 靜態 `10.10.10.9/24`（閘道 `10.10.10.1`），IPv6 由上游 DHCPv6 派發 |

## 服務

- **AdGuard Home**：DNS `53`、網頁介面 `http://10.10.10.9/`（僅 eth0 開放）；上游為本機 mosdns `127.0.0.1:5335`。首次精靈設定已持久化於 `/var/lib/private/AdGuardHome`，之後透過 Web UI 修改。
- **mosdns**：僅監聽 `127.0.0.1:5335`；規則檔存於 `/var/lib/mosdns/rules`（每日更新），狀態目錄 `/var/lib/mosdns` 以 `0700` 持久化。
- **SSH**：`233/tcp`，僅公鑰登入。

## 部署

```bash
just deploy argus root@10.10.10.9
```
