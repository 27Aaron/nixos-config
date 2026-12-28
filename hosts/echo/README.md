# Echo

斐讯 N1（Amlogic S905D）ARM64 无头服务器，通过 [nixos-phicomm-n1](https://github.com/27Aaron/nixos-phicomm-n1) 提供主线内核、精简 BCM43455 无线与蓝牙固件及 `extlinux` 启动链，同样采用 tmpfs 根目录与 `preservation` 持久化。

## 硬件

| 组件 | 规格 | 备注 |
|---|---|---|
| 型号 | 斐讯 N1（Amlogic S905D） | 原厂固件 `V2.19`，链式加载主线 `u-boot-n1.bin`（`u-boot.emmc` 随重建自动同步） |
| CPU | ARM Cortex-A53 四核 | `aarch64-linux`，开启 `headless` 模式禁用显示与媒体模块 |
| 内存 | 2 GB DDR3 | `cma=16M` 释放物理内存，启用 1024 MiB zram 与 `systemd-oomd`；根目录 tmpfs 上限 `512M` |
| 存储 | 8 GB 板载 eMMC（`/dev/mmcblk1`） | 512 MiB FAT32 `BOOT_EMMC` + 约 6.5 GiB Btrfs `NIXOS_ROOT`（`@nix`、`@persistent`、`@tmp`） |
| 网络 | 千兆有线（`end0`）与 BCM43455 Wi-Fi/蓝牙（固定斐讯 OUI MAC） | 由 NetworkManager 管理 |

## 首次切入本配置

原版 `n1-install-emmc` 创建单一顶层 Btrfs 根目录；切到本仓库的 tmpfs + `preservation` 结构前，须从 USB 启动或在切换前备好 Btrfs 子卷与密钥：

1. 在 `NIXOS_ROOT` 创建 `@nix`、`@persistent`、`@tmp` 子卷，将现有 `/nix` 移入 `@nix`。
2. 在 `@persistent/home/aaron/.ssh/id_ed25519` 放入本机专用无口令 ed25519 密钥（`0600`），用 `ssh-to-age` 将公钥登记到 `nix-secrets` 的 `.sops.yaml`，运行 `sops updatekeys` 并更新本仓库 `secrets` 输入。
3. 将既有 NetworkManager Wi-Fi 配置复制到 `@persistent/etc/NetworkManager/system-connections/`（目录 `0700`、文件 `0600`）。
4. 在 `aarch64-linux` 构建机上用 `just deploy echo root@<地址>` 推送并重启（首次之后 SSH 端口切为 `233`）。
