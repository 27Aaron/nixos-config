# Workarounds

追踪临时方案、版本固定与已接受的安全例外，每项均附移除条件，防止上游修复后残留孤立配置。

## How to use

- **新增**：在引入改动的同一提交里追加条目、写明移除条件，并在代码旁注释引用编号。
- **移除**：条件满足后同步删除代码与对应行，在提交信息中注明编号。
- **复查**：nixpkgs 或内核更新后复查相关条目。

`git grep WA-` 可列出所有编号与对应代码。

## Workarounds

| 编号 | 内容与位置 | 原因 | 移除条件 | 新增日期 |
|---|---|---|---|---|
| WA-005 | `programs.ssh.systemd-ssh-proxy.enable = false`：[`modules/core/cli/ssh.nix`](modules/core/cli/ssh.nix) | 被 include 的 systemd drop-in 在 store 中属主为 `nobody`；OpenSSH 10 因此拒绝整份 `ssh_config`，导致 `ssh` 与 `git` 全部失败。 | nixpkgs 或 OpenSSH 不再因该 include 失败。 | 2026-10-20 (#164) |
| WA-010 | 置空 `tmpfiles.d/lastlog2-tmpfiles.conf`：[`modules/hardware/persistence.nix`](modules/hardware/persistence.nix) | 该规则与持久化的 `/var/lib/lastlog` 冲突。 | NixOS 或 preservation 不再冲突，移除覆盖后开机无 tmpfiles 报错。 | 2026-10-16 (#125) |
| WA-025 | mihomo 服务设置 `SKIP_SYSTEM_IPV6_CHECK=true`：[`modules/services/mihomo.nix`](modules/services/mihomo.nix) | mihomo 启动时若 `verifyIP6()` 发现接口尚无全局 IPv6，会清空 IPv6 TUN 与 fake-ip6 配置；networkd 默认 IPv4 就绪即视为 online，DHCPv6 地址可能晚到，导致 IPv6 被关闭直到重启。 | mihomo 支持动态检测 IPv6 或延迟判定；移除后开机即启用 IPv6 TUN。 | 2026-12-15 |
| WA-026 | Proxmox 虚拟机的 GRUB 未锁定编辑器：[`modules/hardware/boot/grub.nix`](modules/hardware/boot/grub.nix) | PVE 仅内网可访问，虚拟机磁盘未加密，控制台权限等同虚拟化管理员；GRUB 密码构不成有效边界。 | 限制虚拟机控制台访问，或改用 Secure Boot 与磁盘加密时重新评估。 | 2026-12-15 |
| WA-027 | 覆盖 `tmpfiles.d/tmp.conf` 仅保留 `/tmp` 规则：[`modules/hardware/persistence.nix`](modules/hardware/persistence.nix) | 上游 `tmp.conf` 的 `q /var/tmp` 与 preservation 的 `/var/tmp` `d` 规则重复，systemd-tmpfiles 会输出 duplicate notice。保留 `/tmp` 的 `q` 规则，开机清空改由 `R!` glob 完成。 | 上游规则不再重复，或可直接覆盖单条规则移除冲突时。 | 2026-12-15 |
| WA-033 | 将 Luciole 的 D-Bus 服务文件重命名为 `org.freedesktop.FileManager1.service`：[`modules/desktop/files/luciole.nix`](modules/desktop/files/luciole.nix) | 上游将提供 `org.freedesktop.FileManager1` 的文件命名为 `dev.noctalia.luciole.FileManager1.service`；dbus-broker 要求文件名与 D-Bus 名称一致并报错。 | 上游 luciole 改名为 `org.freedesktop.FileManager1.service`（构建时 `mv` 会报错提醒移除）。 | 2026-12-17 |
| WA-034 | `systemd.services."user@".after` 排在 `home-manager-<user>.service` 之后：[`modules/core/home-manager.nix`](modules/core/home-manager.nix) | 上游 `home-manager-<user>.service` 仅设 `Before=systemd-user-sessions.service`，未约束 `linger` 用户开机时由 `systemd-logind` 立即拉起的 `user@.service`。tmpfs 根目录下 `~/.config/systemd/user` 尚未链接完成时，用户管理器可能已扫完 `default.target`，同时 `reloadSystemd` 因 daemon 仍在启动跳过 `sd-switch`，导致用户服务漏启。 | 上游 Home Manager 补上对 `user@.service` 的排序，或改用 `home-manager.startAsUserService` 时移除。 | 2026-12-21 |

## Security exceptions

刻意偏离 [AGENTS.md](AGENTS.md) 与 [SECURITY.md](SECURITY.md) 规则的项目，以及需在仓库外部处理的缺口。

| 编号 | 内容与位置 | 原因 | 移除条件 | 新增日期 |
|---|---|---|---|---|
| WA-016 | sops 使用用户 SSH 密钥解密而非 root 专用密钥，所有机密共用同一组收件人：[`modules/core/sops.nix`](modules/core/sops.nix)、`nix-secrets` 的 `.sops.yaml` | 简化密钥管理。 | 整理 `nix-secrets` 时重新评估。 | 2026-10-22 |
| WA-032 | hermes 与 selene 的 TPM2 密钥未设 PIN，开机自动解锁磁盘：[`hosts/hermes/storage.nix`](hosts/hermes/storage.nix)、[`hosts/selene/storage.nix`](hosts/selene/storage.nix)，注册命令见 [SECURITY.md](SECURITY.md#secure-boot) | 开机免输 PIN。两台主机均禁止自动登录（由 `tpm2-unlock` 测试约束）；hermes 睡眠与休眠前通过 `/etc/xdg/kscreenlockerrc` 的 `LockOnResume[$i]=true` 锁定唤醒锁屏（同样由 `tpm2-unlock` 校验），selene 为无头服务器无桌面与自动登录。 | 任一主机开启自动登录、hermes 关闭唤醒锁屏或改用 TPM2 PIN 时重新评估。 | 2026-12-17 |
