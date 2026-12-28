# Charon

Proxmox 虚拟机，以 mihomo TUN 模式接管本机流量，供局域网设备作为网关或代理服务器。

## 硬件

| 组件 | 规格 |
|---|---|
| 平台 | Proxmox VE 虚拟机（QEMU/KVM） |
| 内存 | 1 GB |
| 磁盘 | `/dev/sda`（BIOS + EFI，ESP 256M，不加密） |
| 网络 | `eth0` 静态 `192.168.2.1/24`（网关 `192.168.2.2`），IPv6 由上游 DHCPv6 分配 |
