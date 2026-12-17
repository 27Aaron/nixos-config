# Hydra

Proxmox 上的 NixOS 虛擬機，作為家用實驗室主機：magpie 提供 AI 閘道與網頁介面，mihomo-lite 提供代理。

## 硬體

| 元件 | 規格 |
|---|---|
| 平臺 | Proxmox VE 虛擬機（QEMU/KVM） |
| 記憶體 | 1 GB |
| 磁碟 | `/dev/sda`（不加密，ESP 256M） |
| 網路 | `eth0` 靜態 `10.10.10.254/24`（閘道 `10.10.10.1`），不啟用 IPv6，名稱伺服器為 `10.10.10.1` |
