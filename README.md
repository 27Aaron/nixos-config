<h3 align="center">Aaron's NixOS Config</h3>

<p align="center">
  <img src="https://raw.githubusercontent.com/27Aaron/27Aaron/main/assets/dividers/laser.svg" width="520" alt="" />
</p>

<p align="center">
  <a href="https://nixos.org/"><picture><source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/NixOS-27.05-F29A94?style=for-the-badge&logo=nixos&logoColor=C2A2E8&labelColor=1B1B1D" /><source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/NixOS-27.05-CE514F?style=for-the-badge&logo=nixos&logoColor=7D5EA0&labelColor=F7F2EE" /><img alt="NixOS 27.05" src="https://img.shields.io/badge/NixOS-27.05-F29A94?style=for-the-badge&logo=nixos&logoColor=C2A2E8&labelColor=1B1B1D" /></picture></a>
  <a href="https://github.com/nix-community/home-manager"><picture><source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/Home%20Manager-declarative-F29A94?style=for-the-badge&logo=nixos&logoColor=C2A2E8&labelColor=1B1B1D" /><source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/Home%20Manager-declarative-CE514F?style=for-the-badge&logo=nixos&logoColor=7D5EA0&labelColor=F7F2EE" /><img alt="Home Manager" src="https://img.shields.io/badge/Home%20Manager-declarative-F29A94?style=for-the-badge&logo=nixos&logoColor=C2A2E8&labelColor=1B1B1D" /></picture></a>
  <a href="https://github.com/nix-community/preservation"><picture><source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/Root-tmpfs-F29A94?style=for-the-badge&logo=linux&logoColor=F2C478&labelColor=1B1B1D" /><source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/Root-tmpfs-CE514F?style=for-the-badge&logo=linux&logoColor=B8781C&labelColor=F7F2EE" /><img alt="tmpfs 根目录" src="https://img.shields.io/badge/Root-tmpfs-F29A94?style=for-the-badge&logo=linux&logoColor=F2C478&labelColor=1B1B1D" /></picture></a>
  <a href="https://github.com/Mic92/sops-nix"><picture><source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/Secrets-sops--nix-F29A94?style=for-the-badge&logo=gnuprivacyguard&logoColor=8BC799&labelColor=1B1B1D" /><source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/Secrets-sops--nix-CE514F?style=for-the-badge&logo=gnuprivacyguard&logoColor=3D8051&labelColor=F7F2EE" /><img alt="sops-nix 机密管理" src="https://img.shields.io/badge/Secrets-sops--nix-F29A94?style=for-the-badge&logo=gnuprivacyguard&logoColor=8BC799&labelColor=1B1B1D" /></picture></a>
</p>

## 概览

管理虚拟机与物理机的 NixOS flake 配置：

- **tmpfs 根目录**：`/` 每次开机清空，需要保留的状态按模块通过 [preservation](https://github.com/nix-community/preservation) 挂载到 Btrfs 子卷，目录默认 `0700`、文件默认 `0600`。
- **可组合模块**：`core/` 之外的模块默认关闭并自动发现；Home Manager 配置通过 `hm'` 与系统配置同文件维护，主机目录只放功能开关与单机硬件配置。
- **隔离机密**：凭据以 `sops-nix` 加密存于私有 `nix-secrets` 仓库，由主机 ed25519 SSH 密钥在激活时解密。
- **求值安全门禁**：构建前运行 `just check`，对全部主机校验防火墙端口、受信任缓存、内核 sysctl 与持久化目录权限。

## 主机

| 主机 | 设备 | 角色 |
|---|---|---|
| [Argus](hosts/argus/) | Proxmox 虚拟机 | 局域网 DNS 过滤与分流（`AdGuard Home`、`mosdns`） |
| [Charon](hosts/charon/) | Proxmox 虚拟机 | 局域网网关与代理（`mihomo` TUN、IPv6） |
| [Hydra](hosts/hydra/) | Proxmox 虚拟机 | AI 网关与代理（`magpie`、`mihomo-lite`） |
| [Hermes](hosts/hermes/) | 机械革命无界 14XA（Ryzen 7 8845HS） | 笔记本电脑（`Niri`、`Noctalia`、LUKS + TPM2、`lanzaboote`） |
| [Selene](hosts/selene/) | 零刻 SER6 Pro VEST（Ryzen 7 7735HS） | 无头开发服务器（Rust 内存盘、`magpie`、SMB3、LUKS + TPM2、`lanzaboote`） |
| [Echo](hosts/echo/) | 斐讯 N1（Amlogic S905D） | ARM64 无头服务器（Wi-Fi/蓝牙、8 GB eMMC） |

## 目录结构

| 路径 | 内容 |
|---|---|
| [`hosts/`](hosts/README.md) | 自动发现的主机目录（`nixosConfigurations.<name>`） |
| [`modules/`](modules/README.md) | 按用途分类的 NixOS 模块（内联 Home Manager 配置） |
| [`tests/`](tests/README.md) | 覆盖全部主机的安全求值断言 |
| [`vars/`](vars/) | 共享非机密值（用户名、SSH 公钥等） |
| [`lib/`](lib/) | 模块自动收集器与共享服务辅助函数 |

## 安全与临时方案

[SECURITY.md](SECURITY.md) 记录安全控制、求值测试、受信任输入、机密管理、Secure Boot 与更新流程；[WORKAROUNDS.md](WORKAROUNDS.md) 追踪临时方案、版本固定与安全例外及其移除条件。

## 参考

- [Misterio77/Foundry](https://github.com/Misterio77/Foundry)
- [ryan4yin/nix-config](https://github.com/ryan4yin/nix-config)
- [xddxdd/nixos-config](https://github.com/xddxdd/nixos-config)
