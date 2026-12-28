# Argus

Proxmox 虚拟机，担任局域网 DNS 服务器：AdGuard Home 在局域网监听 53 端口，过滤广告后转发给本机 mosdns 做国内外分流；国外查询走 Google 与 Cloudflare DoH（经 OPNsense 分流至 Charon）。DNS 返回真实 IP，OPNsense 按目标 IP 分流，国内直连、国外走 mihomo。

## 硬件

PVE 虚拟机硬件与选项设置见 [hosts/README.md](../README.md#proxmox-ve-虚拟机)。

| 组件 | 规格 |
|---|---|
| 平台 | Proxmox VE 虚拟机（QEMU/KVM，Q35 + SeaBIOS） |
| CPU | 4 核（Intel Celeron J4125） |
| 内存 | 1 GB |
| 磁盘 | 20 GB `/dev/sda`（VirtIO SCSI，BIOS + EFI，ESP 256M，不加密） |
| 网络 | VirtIO `eth0`（`Multiqueue = 4`），静态 `10.10.10.9/24`（网关 `10.10.10.1`），IPv6 由上游分配 |
