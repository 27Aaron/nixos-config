# Hydra

Proxmox 虚拟机，家用实验室主机：magpie 提供 AI 网关与网页端，mihomo-lite 提供代理。

## 硬件

| 组件 | 规格 |
|---|---|
| 平台 | Proxmox VE 虚拟机（QEMU/KVM） |
| 内存 | 1 GB |
| 磁盘 | `/dev/sda`（BIOS + EFI，ESP 256M，不加密） |
| 网络 | `eth0` 静态 `10.10.10.254/24`（网关 `10.10.10.1`），关闭 IPv6，DNS 为 `10.10.10.1` |
