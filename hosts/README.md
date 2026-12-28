# 主机

每台机器一个目录，目录名即主机名；`hosts/default.nix` 自动发现，新增主机无需改 flake。

```text
hosts/
└── {host}/    # 一台 NixOS 主机
```

## 主机目录结构

- `default.nix`：主机功能开关、时区与 `stateVersion`。
- 其他 `.nix` 文件：单机硬件与网络配置，按主题拆文件（如 `network.nix`）。
- `README.md`：硬件规格与固件备忘。

多机共享配置放 `modules/`。

## 新增主机

1. 创建 `hosts/{host}/default.nix` 与 `hosts/{host}/README.md`，更新根目录 `README.md` 的主机表。
2. 在私有 `nix-secrets` 的 `.sops.yaml` 加入该主机 SSH 密钥，运行 `sops updatekeys`。
3. 在 `tests/security.nix` 的 `openPorts` 登记对外端口（见 `tests/README.md`）。
4. 需要远程部署时开启 `services'.openssh.rootLogin`（或 `profiles'.server`），再运行 `just deploy {host} root@{addr}`。
5. 运行 `just check` 与 `just build {host}`，确认测试与构建通过。

## Proxmox VE 虚拟机

启用 `hardware'.kvm-guest` 的虚拟机在 PVE 侧按以下配置对齐虚拟硬件：

- **磁盘（`scsi0`）**：SCSI 控制器选 `VirtIO SCSI single`；磁盘勾选 `IO thread`、`SSD 仿真`（使客户机 `rotational=0`，让 Btrfs 自动启用 `ssd` 分配策略并避免机械盘大块预读）与 `丢弃`（将 Btrfs `discard=async` 与 `fstrim` 透传给镜像文件和底层 SSD），缓存保持默认无缓存，异步 IO 保持 `io_uring`。
- **网络（`net0`）**：型号选 `VirtIO`，`Multiqueue` 设为虚拟机 vCPU 核数以跨核分摊软中断；未使用 PVE 防火墙时取消勾选网卡的 `防火墙`，省去宿主机额外网桥与 `veth` 转发。
- **选项**：启用 `QEMU Guest Agent`；无头虚拟机关闭 `使用平板指针`，消除宿主机 QEMU 持续的 USB 轮询开销。
- **生效方式**：修改虚拟机硬件或选项后，须从 PVE 控制台执行「重启」或先关机再启动以重建宿主机 QEMU 进程；客户机内执行 `reboot` 不会加载待生效硬件改动。
