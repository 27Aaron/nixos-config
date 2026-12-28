# Charon

Proxmox 虚拟机，以 mihomo TUN 模式接管本机流量，供局域网设备作为网关或代理服务器。

## 硬件

PVE 虚拟机硬件与选项设置见 [hosts/README.md](../README.md#proxmox-ve-虚拟机)。

| 组件 | 规格 |
|---|---|
| 平台 | Proxmox VE 虚拟机（QEMU/KVM，Q35 + SeaBIOS） |
| CPU | 4 核（Intel Celeron J4125） |
| 内存 | 1 GB |
| 磁盘 | 20 GB `/dev/sda`（VirtIO SCSI，BIOS + EFI，ESP 256M，不加密） |
| 网络 | VirtIO `eth0`（`Multiqueue = 4`），静态 `192.168.2.1/24`（网关 `192.168.2.2`），IPv6 由上游分配 |
