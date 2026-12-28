# Selene

零刻 SER6 Pro VEST 迷你主机，无头开发服务器，提供 SSH 远程开发、32 GB Rust 内存盘构建缓存、magpie 网关及网页端（`http://selene.local:3430`）与 `WorkSpace` 的 SMB3 共享（`smb://selene.local/WorkSpace`）。

## 硬件

| 组件 | 规格 | 备注 |
|---|---|---|
| 型号 | Beelink SER6 Pro VEST | BIOS `113`（AMI `5.24`） |
| CPU | AMD Ryzen 7 7735HS | 8 核 16 线程 |
| 内存 | 64 GB DDR5 | 约 58 GiB 供系统使用；32 GB zram，32 GB Rust target 内存盘 |
| 存储 | UncertainTruth LX700 2 TB NVMe | LUKS + Btrfs，1G ESP，不设休眠 swapfile |
| 网络 | NetworkManager（`wlp3s0` / `enp2s0`） | 当前通过 Wi-Fi 连接（`10.10.10.20/24`） |
| TPM | 有（`/dev/tpm0`） | TPM2 PCR 7 解锁（无 PIN，见 WA-032） |

## Secure Boot 与磁盘解锁

用 `lanzaboote` 配合自建密钥签名引导（仅注册自建密钥，不含 Microsoft 密钥），并以 TPM2（PCR 7）自动解锁 LUKS，完整步骤见 [SECURITY.md（Secure Boot）](../../SECURITY.md#secure-boot)。TPM2 失效时须外接键盘输入 LUKS 密码启动后重新注册（未启用 initrd SSH）。
