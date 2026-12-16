# Hydra

Proxmox 上的 NixOS 虛擬機，作為家用實驗室主機：magpie 提供 AI 閘道與網頁介面，mihomo-lite 提供代理。

## 硬體

| 元件 | 規格 |
|---|---|
| 平臺 | Proxmox VE 虛擬機（QEMU/KVM） |
| 記憶體 | 1 GB |
| 磁碟 | `/dev/sda`（不加密，ESP 256M） |
| 網路 | `eth0` 靜態 `10.10.10.254/24`（閘道 `10.10.10.1`），不啟用 IPv6，名稱伺服器為 `10.10.10.1` |

## 服務

- **magpie**：網頁介面 `http://10.10.10.254`（`3430/tcp` 僅 eth0 開放，80 經 nftables 轉入），環境金鑰由 sops 提供。
- **mihomo-lite**：混合代理埠 `7890` 與 zashboard（`9090`）僅 eth0 開放；設定檔僅在首次部署時初始化，之後直接編輯 `/etc/mihomo/config.yaml`。
- **Claude Code**：透過 `development'.claude-code` 提供 CLI 代理。
- **SSH**：`233/tcp`，僅公鑰登入。

## 部署

```bash
just deploy hydra root@10.10.10.254
```
