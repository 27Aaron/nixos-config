# Security

本文件记录安全控制与对应检查、受信任 flake 输入，以及机密、Secure Boot 与更新流程。配置中的控制须经[运行时检查](#runtime-checks)确认实际生效；已接受的例外见 [WORKAROUNDS.md](WORKAROUNDS.md#security-exceptions)。

## Controls and how they are checked

每次 `just check` 都会对所有主机执行 [`tests/security.nix`](tests/security.nix) 中的全部求值用例，任一控制退化即失败。

| 控制 | 位置 | 测试 |
|---|---|---|
| Nix 受信任用户仅限 `root`，daemon 仅限 `@wheel`，强制签名校验 | [`modules/core/nix.nix`](modules/core/nix.nix) | `nix-trust`、`daemon-access` |
| 受信任 substituter 与公钥清单（仅官方 `cache.nixos.org`） | [`modules/core/nix.nix`](modules/core/nix.nix) | `nix-caches` |
| sshd 仅接受密钥认证，除非开启 `services'.openssh.rootLogin` 否则禁止 root 登录，关闭 X11 转发 | [`modules/services/openssh.nix`](modules/services/openssh.nix) | `ssh` |
| 启用 SSH 的主机默认由 fail2ban 封禁 SSH 爆破（含公钥探测与 preauth 滥用），jail 监听实际 sshd 端口，状态目录以 `0700` 持久化 | [`modules/services/fail2ban.nix`](modules/services/fail2ban.nix)、[`modules/services/openssh.nix`](modules/services/openssh.nix) | `ssh-bruteforce`、`private-state` |
| 各主机防火墙开放端口、`extraInputRules` / `extraForwardRules` 与自定义 `nftables.tables` 清单 | 开放端口的服务 | `firewall` |
| AdGuard Home 的 53 与网页端口均仅放行私网 IPv4 与 ULA/链路本地 IPv6 源地址，防止双栈接口向公网暴露解析器或管理面；状态目录以 `0700` 创建 | [`modules/services/adguardhome.nix`](modules/services/adguardhome.nix) | `firewall`、`state-directory-modes` |
| mihomo 订阅链接与控制器密钥由 sops 渲染后经 systemd `LoadCredential` 注入；`allowLan` 的代理与控制器端口仅放行私网 IPv4 与 ULA/链路本地 IPv6 源地址，`gateway` 模式启用 `filterForward` 并按 `lanInterface` 约束转发流量 | [`modules/services/mihomo.nix`](modules/services/mihomo.nix) | `firewall` |
| mDNS 仅发布主机名，禁止用户进程自行发布服务 | [`modules/services/avahi.nix`](modules/services/avahi.nix) | `mdns` |
| 配置中不含密码或哈希，密码在创建用户前解密 | [`modules/core/users.nix`](modules/core/users.nix) | `password-source` |
| sops 仅使用用户 SSH 密钥解密，不设独立密钥文件 | [`modules/core/sops.nix`](modules/core/sops.nix) | `sops-key` |
| 每台主机只启用一个引导程序（`systemd-boot`、`lanzaboote`、`grub` 或 `generic-extlinux-compatible`）；systemd-boot 与 lanzaboote 关闭编辑器（GRUB 例外见 WA-026），账号不可变 | [`modules/hardware/boot/`](modules/hardware/boot/)、[`users.nix`](modules/core/users.nix) | `boot-and-accounts`、`bootloader` |
| lanzaboote Secure Boot 密钥（`/var/lib/sbctl`）以 `0700` 持久化 | [`modules/hardware/boot/lanzaboote.nix`](modules/hardware/boot/lanzaboote.nix) | `private-state` |
| TPM2 磁盘解锁仅用于 Secure Boot 主机，绑定 PCR 7，禁止自动登录；Plasma 桌面主机通过 `/etc/xdg/kscreenlockerrc` 锁定唤醒锁屏 | [`modules/hardware/disko.nix`](modules/hardware/disko.nix)、[`modules/desktop/session/plasma.nix`](modules/desktop/session/plasma.nix) | 模块 assertion、`tpm2-unlock` |
| 内核 sysctl 基线（含禁用 `kexec_load` 与 ICMP redirects）、KSPP 启动参数、禁用内核模块、保留 user namespace | [`modules/core/kernel.nix`](modules/core/kernel.nix) | `kernel` |
| 禁止通过 shell 别名绕过 AI 代理权限提示 | [`modules/development/claude-code.nix`](modules/development/claude-code.nix) | `agent-trust` |
| magpie 环境密钥由 sops 以 `0400` 解密；网页端仅用非特权端口，对外低端口通过 nftables 转发（如启用 `redirectPort`） | [`modules/services/magpie.nix`](modules/services/magpie.nix) | `firewall`、`private-state`、`unprivileged-port-start` |
| Samba 仅启用 smbd（关闭 nmbd 与 winbindd），强制 SMB3 与传输加密，禁止访客与 root 登录，仅开放 TCP 445，状态目录以 `0700` 持久化 | [`modules/services/samba.nix`](modules/services/samba.nix) | `firewall`、`private-state`、`samba` |
| 所有持久化路径默认以 `0700`/`0600` 创建（白名单中的共享目录与文件除外），且服务的 systemd `StateDirectoryMode`/`ConfigurationDirectoryMode` 不会在启动时放宽权限 | 各模块的 `preservation'` 条目与 `systemd.services.*.serviceConfig.{State,Configuration}DirectoryMode` | `private-state`、`state-directory-modes` |

### Runtime checks

改动安全配置并 switch 或重启后，执行以下验证：

```bash
nix config show trusted-users                      # root
nix config show allowed-users                      # @wheel
sudo sshd -T | grep -E '^(permitrootlogin|passwordauthentication) '   # no / no（开启 rootLogin 的主机为 prohibit-password / no）
sudo fail2ban-client status sshd                     # 启用 SSH 的主机：jail 已启用且监听 233 端口
sudo nft list chain inet nixos-fw input-allow      # 仅有预期端口
systemctl --failed                                 # 无失败单元
systemctl show trash-empty -p NoNewPrivileges -p PrivateDevices -p ProtectSystem  # 启用 desktop'.trash 的主机：true true strict
# TPM2 无 PIN Plasma 桌面主机：确认 kscreenlockerrc 锁定了睡眠/休眠前锁屏
cat /etc/xdg/kscreenlockerrc                       # 包含 LockOnResume[$i]=true
bootctl status | grep 'Secure Boot'                # Secure Boot 主机：enabled (user)
sudo sbctl verify                                  # Secure Boot 主机：每个 stub 均已签名
```

## Flake inputs

以下输入都会影响系统执行内容，其中提供系统模块的输入在激活阶段以 root 运行。更新时按 [AGENTS.md（Flake lock bumps）](AGENTS.md#flake-lock-bumps) 审查。

| 输入 | 提供 | 跟踪方式 |
|---|---|---|
| `nixpkgs` | 系统核心与软件包集 | `nixos-unstable` |
| `home-manager` | 用户环境 | 默认分支 |
| `disko` | NixOS 分区与文件系统 | 默认分支 |
| `preservation` | NixOS 状态持久化 | 默认分支 |
| `lanzaboote` | Secure Boot 引导程序与签名工具 | 发行标签 |
| `sops-nix` | 机密解密 | 默认分支 |
| `llm-agents` | AI 编程代理软件包 | 默认分支 |
| `magpie` | 官方发布的 magpie 二进制 | 默认分支 |
| `nixos-phicomm-n1` | 斐讯 N1 硬件模块与无线固件 | 发行标签 |
| `secrets` | 私有配置仓库 | 默认分支 |

## Secrets

机密存于私有 `nix-secrets` 仓库，由 sops-nix 在激活时用各主机的 `~/.ssh/id_ed25519`（ed25519，无口令）解密。

非 root 编辑机密：

```fish
set -x SOPS_AGE_KEY (ssh-to-age -private-key -i ~/.ssh/id_ed25519)
sops users/hashed-password.yaml
set -e SOPS_AGE_KEY
```

轮换主机密钥：

1. 用临时文件名生成新密钥，运行 `ssh-to-age < new.pub` 获取收件人。
2. 在 `nix-secrets` 的 `.sops.yaml` 中替换该主机的收件人，并用仍能解密的密钥对每个文件执行 `sops updatekeys`。
3. 更新本仓库的 `secrets` 输入，再把新密钥移至 `~/.ssh/id_ed25519` 并执行 switch。

## Secure Boot

启用 `hardware'.lanzaboote` 的主机通过 systemd-boot stub 启动，由自建密钥（`/var/lib/sbctl`，`0700` 持久化）签名。密钥写入固件前，每一步都可切回 `hardware'.systemd-boot` 恢复。

1. 首次 switch 前生成密钥并复制到持久化卷，防止空的 `/persistent/var/lib/sbctl` bind mount 覆盖新密钥：

   ```bash
   sudo nix shell nixpkgs#sbctl -c sbctl create-keys
   sudo cp -a /var/lib/sbctl /persistent/var/lib/
   sudo chmod 700 /persistent/var/lib/sbctl
   sudo ls /var/lib/sbctl/keys /persistent/var/lib/sbctl/keys   # 两处均包含 PK、KEK 与 db
   ```

2. 将 `hardware'.systemd-boot` 替换为 `hardware'.lanzaboote` 并执行 `just switch`。确认 `sudo sbctl verify` 中除 `/boot/EFI/nixos/` 下的内核与 initrd 外均已签名。

   删除旧的 systemd-boot 启动项（lanzaboote 不再维护它们，且会启动未签名内核；`/boot` 仅 root 可读，须在 root shell 中展开通配符）：

   ```bash
   sudo sh -c 'rm -v /boot/loader/entries/nixos-*.conf'
   sudo bootctl list | grep source   # 只剩 /boot/EFI/Linux/nixos-generation-*.efi
   ```

3. 在关闭 Secure Boot 状态下重启一次，确认系统可正常启动且 `/var/lib/sbctl/keys` 保留。
4. 在固件中设置管理员密码并清除平台密钥，使 Secure Boot 进入 Setup Mode（如 *Reset To Setup Mode* 或 *Delete PK*）。不要清除全部 Secure Boot 变量，以免删掉吊销列表（dbx）。
5. 回到 NixOS，确认 `sudo sbctl status` 显示 `Setup Mode: ✗ Enabled` 后运行 `sudo sbctl enroll-keys`。重启退出 Setup Mode（必要时在固件中开启 Secure Boot），确认 `bootctl status` 显示 `Secure Boot: enabled (user)`。

若主机需要引导 Microsoft 签名介质或固件加载 option ROM（由 Microsoft 密钥签名），`enroll-keys` 须加 `--microsoft`。可通过 TPM 事件日志检查是否存在 option ROM（每条对应 `EV_EFI_BOOT_SERVICES_DRIVER`）：第一条命令统计该事件，第二条统计总事件以确认日志可读；后者非零且前者为零即无 option ROM：

```bash
sudo nix shell nixpkgs#tpm2-tools -c sh -c 'tpm2_eventlog /sys/kernel/security/tpm0/binary_bios_measurements' | grep -c EV_EFI_BOOT_SERVICES_DRIVER
sudo nix shell nixpkgs#tpm2-tools -c sh -c 'tpm2_eventlog /sys/kernel/security/tpm0/binary_bios_measurements' | grep -c EventType
```

NixOS 安装镜像未经自建密钥签名，救援前须先在固件中关闭 Secure Boot。安装中断导致签名失败时参考 [lanzaboote 故障排查指南](https://github.com/nix-community/lanzaboote/blob/v1.2.0/docs/explanation/troubleshooting.md)。

如果保留固件原有密钥（仅临时关闭 Secure Boot，不清除密钥）并用备份的 `sbctl` 直接重装已启用 `hardware'.lanzaboote` 的主机，无需重新进入 Setup Mode 或运行 `sbctl enroll-keys`。`nixos-install` 期间 preservation 尚未挂载，须先把备份还原到持久化卷再 bind mount 进 chroot 供 `lzbt` 签名；上游 `lzbt` 也不会创建 EFI NVRAM 启动项，重建 ESP 后须用 `efibootmgr` 补建：

```bash
mkdir -p /mnt/persistent/var/lib/sbctl /mnt/var/lib/sbctl
cp -a <backup-sbctl>/. /mnt/persistent/var/lib/sbctl/
chown -R root:root /mnt/persistent/var/lib/sbctl
chmod -R go-rwx /mnt/persistent/var/lib/sbctl
mount --bind /mnt/persistent/var/lib/sbctl /mnt/var/lib/sbctl
# 执行 nixos-install 后：
efibootmgr --create --disk <disk> --part 1 --label "Linux Boot Manager" --loader '\EFI\systemd\systemd-bootx64.efi'
umount /mnt/var/lib/sbctl
```

进系统确认 `sudo sbctl verify` 正常后在固件中重新开启 Secure Boot，待 `sudo bootctl status` 显示 `Secure Boot: enabled (user)` 再注册 TPM2（关闭状态下注册的 PCR 7 开启后无法解封）。

启用 Secure Boot 后，配置了 `hardware'.disko.luks.tpm2` 的主机可注册 TPM2 解锁。密钥仅绑定 PCR 7（记录 Secure Boot 状态与验证证书），系统更新后无需重新注册：

```bash
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/disk/by-partlabel/disk-main-luks
```

未加 `--tpm2-with-pin=yes` 时磁盘开机自动解锁，因此 `tpm2-unlock` 测试禁止自动登录，睡眠与休眠前也须锁定会话，并登记在 [WORKAROUNDS.md（Security exceptions）](WORKAROUNDS.md#security-exceptions)。更换 Secure Boot 密钥会改变 PCR 7，须加 `--wipe-slot=tpm2` 重新注册；保留密码槽位作为备用。

## Updating

1. 更新输入（`just update` 或 `just update-input <name>`），按 [AGENTS.md（Flake lock bumps）](AGENTS.md#flake-lock-bumps) 审查变更。
2. 确认 `just check` 通过，并查看 `just build` 输出的软件包差异。
3. 运行 `just switch`。若 `readlink -f /run/booted-system/kernel` 与 `readlink -f /nix/var/nix/profiles/system/kernel` 不同，重启以加载新内核与 initrd。
4. 异常时通过启动菜单或 `nixos-rebuild switch --rollback` 回滚。

至少每周检查一次更新；在用软件包出现已知被利用漏洞时立即处理。关注来源：[NixOS 安全公告](https://github.com/NixOS/nixpkgs/security/advisories)、[CISA KEV 目录](https://www.cisa.gov/known-exploited-vulnerabilities-catalog)。

## If compromise is suspected

1. 断开网络连接。
2. 在另一台受信任主机上轮换该机持有的全部凭据：账号密码、SSH 密钥（从 [`vars/`](vars/) 与 GitHub 移除旧公钥）、令牌，以及该机可解密的 `nix-secrets` 机密。
3. 用本 flake 重新安装系统，只恢复经过验证的数据。清理运行中的系统或回滚旧代都无法排除入侵。
