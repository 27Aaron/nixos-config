# Charon

Proxmox 上的 NixOS 虛擬機，以 mihomo TUN 模式接管本機流量，供區網裝置作為閘道或代理伺服器。

## 硬體

| 元件 | 規格 |
|---|---|
| 平臺 | Proxmox VE 虛擬機（QEMU/KVM） |
| 記憶體 | 1 GB |
| 磁碟 | `/dev/sda`（BIOS + EFI，不加密） |
| 網路 | `eth0` 靜態 `192.168.2.1/24`（閘道 `192.168.2.2`），IPv6 由上游 DHCPv6 派發 |

## 服務

- **mihomo**：TUN 透明代理閘道（IPv4／IPv6 雙棧），混合代理埠 `7890` 與 zashboard（`9090`）僅 eth0 開放；訂閱與控制密鑰由 sops 模板注入。
- **SSH**：`233/tcp`，僅公鑰登入。

## 部署

```bash
just deploy charon root@192.168.2.1
```
