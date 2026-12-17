# Argus

Proxmox 上的 NixOS 虛擬機，擔任區網 DNS 伺服器：AdGuard Home 在區網監聽 53 埠，過濾廣告後轉送本機 mosdns 做中國／國外分流；國外查詢走 Google 與 Cloudflare DoH（經 OPNsense 分流至 Charon）。DNS 返回真實 IP，OPNsense 依目的 IP 分流，國內直連、國外走 mihomo。

## 硬體

| 元件 | 規格 |
|---|---|
| 平臺 | Proxmox VE 虛擬機（QEMU/KVM） |
| 記憶體 | 1 GB |
| 磁碟 | `/dev/sda`（SATA，不加密） |
| 網路 | `eth0` 靜態 `10.10.10.9/24`（閘道 `10.10.10.1`），IPv6 由上游 DHCPv6 派發 |
