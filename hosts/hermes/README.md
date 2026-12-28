# Hermes

机械革命无界 14XA（WUJIE14XA）笔记本电脑，AMD Ryzen 7 8845HS。采用磁盘加密、Secure Boot 与电源管理，桌面环境使用 Niri、Noctalia、Noctalia Greeter 与 Luciole。

## 硬件

| 组件 | 规格 | 备注 |
|---|---|---|
| 型号 | MECHREVO WUJIE14XA（主板 WUJIE14-GX4HRXL） | BIOS `N.1.14MRO50` |
| CPU | AMD Ryzen 7 8845HS，8 核 16 线程 | |
| 内存 | 32 GB | 约 29 GiB 供系统使用，其余保留给核显 |
| GPU | AMD Radeon 780M（HawkPoint1） | `1002:1900`，`amdgpu` |
| Wi-Fi | MediaTek MT7922（802.11ax） | `14c3:7922`，`mt7921e` |
| 以太网 | Motorcomm YT6801 千兆网卡 | `1f0a:6801`，需 Linux 7.0 及以上 |
| 存储 | Crucial P3 Plus 1 TB NVMe（`CT1000P3PSSD8`） | LUKS + Btrfs，1G ESP，32769M swapfile |
| TPM | 有（`/dev/tpm0`） | TPM2 PCR 7 解锁（无 PIN，见 WA-032） |
| 睡眠 | 仅支持 `s2idle`（无 S3） | 电池合盖睡眠 1 小时后休眠，接电维持睡眠 |

## Secure Boot 与磁盘解锁

用 `lanzaboote` 配合自建密钥签名引导，开启 Secure Boot 后注册 TPM2（PCR 7）解锁，完整步骤见 [SECURITY.md（Secure Boot）](../../SECURITY.md#secure-boot)。
