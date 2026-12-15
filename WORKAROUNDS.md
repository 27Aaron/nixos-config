# Workarounds

本清單追蹤暫時性權宜做法、版本釘選與已接受的安全例外，每項均附移除條件，避免上游修復後殘留無主設定。

## How to use

- **新增**：於引入變更的同一提交新增一列、載明移除條件，並在程式碼旁註解引用編號。
- **移除**：條件達成後同步刪除程式碼與該列，並於提交訊息註明編號。
- **檢查**：nixpkgs、核心或 BIOS 更新後，複查相依條目。

`git grep WA-` 可列出所有編號與對應程式碼。

## Workarounds

| 編號 | 內容與位置 | 原因 | 移除條件 | 新增日期 |
|---|---|---|---|---|
| WA-002 | 休眠後以 `lid_init_state=open` 重新綁定 `acpi-button`：[`hosts/hermes/power.nix`](hosts/hermes/power.nix) | `HibernateMode=shutdown` 會切斷電源，開蓋因此不送事件，`_LID` 又從映像還原成關閉，logind 便一再重新進入睡眠。 | 移除這個 hook 後，從休眠恢復不再重新進入睡眠。BIOS 或核心更新後檢查。 | 2026-10-22 (#177) |
| WA-003 | 恢復後重新綁定 I2C 觸控板（`UNIW0001`、`i2c_hid_acpi`）：[`hosts/hermes/power.nix`](hosts/hermes/power.nix) | 休眠後觸控板不會重新列舉。 | 不重新綁定，恢復後觸控板也能運作。BIOS 或核心更新後檢查。 | 2026-10-22 (#176) |
| WA-004 | `boot.consoleLogLevel = 3`：[`hosts/hermes/hardware.nix`](hosts/hermes/hardware.nix) | 韌體的 ACPI 錯誤會洗滿開機畫面，但仍保留在 journal。 | BIOS 更新修好 ACPI 表。 | 2026-10-18 (#148) |
| WA-005 | `programs.ssh.systemd-ssh-proxy.enable = false`：[`modules/core/cli/ssh.nix`](modules/core/cli/ssh.nix) | 被 include 的 systemd drop-in 在 store 中的擁有者為 `nobody`；OpenSSH 10 因此拒絕整份 `ssh_config`，每個 `ssh` 與 `git` 呼叫都會失敗。 | nixpkgs 或 OpenSSH 不再因這個 include 失敗。 | 2026-10-20 (#164) |
| WA-006 | `~/.ssh/config` 在啟用時複製，而不是由 `home.file` 建立連結：[`modules/development/cli.nix`](modules/development/cli.nix) | OpenSSH 10 要求 `~/.ssh/config` 由使用者擁有；Home Manager 的連結指向 root 擁有的 store 檔案。 | Home Manager 或 OpenSSH 接受 store 連結。 | 2026-10-19 (#157) |
| WA-008 | keyd 把 `rightcontrol` 對應到它自己：[`hosts/hermes/keyboard.nix`](hosts/hermes/keyboard.nix) | keyd 預設會把右 Ctrl 併入左 Ctrl。 | keyd 會區分右手的修飾鍵。 | 2026-10-19 (#160) |
| WA-010 | 空的 `tmpfiles.d/lastlog2-tmpfiles.conf`：[`modules/hardware/persistence.nix`](modules/hardware/persistence.nix) | 它的規則與持久化的 `/var/lib/lastlog` 衝突。 | NixOS 或 preservation 不再衝突；確認移除覆寫後開機沒有 tmpfiles 錯誤。 | 2026-10-16 (#125) |
| WA-011 | 空的 `plugdev` 群組：[`modules/hardware/yubikey.nix`](modules/hardware/yubikey.nix) | libfido2 的 udev 規則寫了 `GROUP="plugdev"`，NixOS 卻沒有這個群組，每次開機記錄數百則解析錯誤；存取權本來就由 `TAG+="uaccess"` 授予。 | nixpkgs 裡的 libfido2 規則拿掉 `plugdev`。 | 2026-10-20 (#163) |
| WA-024 | 開機與睡眠、休眠恢復後以 `acpi_call` 呼叫 EC 的 `ECRW` 關掉鍵盤背光：[`hosts/hermes/keyboard-backlight.nix`](hosts/hermes/keyboard-backlight.nix) | EC 每次上電都會打開背光。上游的 `uniwill-laptop` 驅動提供 `kbd_backlight` 裝置，但 NixOS 核心沒有啟用 `CONFIG_X86_PLATFORM_DRIVERS_UNIWILL`，它的 DMI 清單也只有 TUXEDO 的 `GXxHRXx`，不含這張 `WUJIE14-GX4HRXL`。 | NixOS 核心提供 `uniwill-laptop` 且不需 `force` 就能支援這張主機板；屆時改用 `kbd_backlight` 裝置，由 systemd-backlight 記住狀態。核心更新後檢查。 | 2026-10-29 |
| WA-025 | mihomo 服務設定 `SKIP_SYSTEM_IPV6_CHECK=true`：[`modules/services/network/mihomo/full.nix`](modules/services/network/mihomo/full.nix)、[`modules/services/network/mihomo/lite.nix`](modules/services/network/mihomo/lite.nix) | mihomo 啟動時 `verifyIP6()` 若介面尚無全域 IPv6 會清除 IPv6 TUN 與 fake-ip6 設定；服務在 `network-online.target` 後啟動，但 networkd 預設 IPv4 就緒即算 online，DHCPv6 位址可能晚到，導致 IPv6 被關閉直到重啟。 | mihomo 支援動態偵測 IPv6 或在 IPv6 就緒後才決定停用；確認移除後開機即啟用 IPv6 TUN。 | 2026-12-15 |
| WA-026 | Proxmox VM 的 GRUB 未鎖定編輯器：[`modules/hardware/boot/grub.nix`](modules/hardware/boot/grub.nix) | PVE 僅自家可存取，VM 磁碟未加密，控制台權限等同虛擬化管理員；GRUB 密碼無法形成有效邊界。 | 限制 VM 控制台存取，或改用 Secure Boot 與磁碟加密時重新檢討。 | 2026-12-15 |
| WA-027 | 遮蔽上游 `tmp.conf` 與 `systemd-nspawn.conf` 的重複 tmpfiles 規則：[`modules/hardware/persistence.nix`](modules/hardware/persistence.nix) | 上游 `tmp.conf` 的 `q /tmp`、`q /var/tmp` 與 `boot.tmp.cleanOnBoot`／preservation 的 `D!` 規則重複，`systemd-nspawn.conf` 的 `Q /var/lib/machines` 與持久化目錄的 `d` 規則重複；systemd-tmpfiles 會記錄 duplicate notice。 | 上游規則不再重複，或可直接以覆寫單條規則的方式移除時。 | 2026-12-15 |
| WA-028 | `acpi.ec_no_wakeup=1`：[`hosts/hermes/hardware.nix`](hosts/hermes/hardware.nix) | 嵌入式控制器（EC）會送出虛假喚醒，沒有這個參數時合蓋會立刻從 s2idle 醒來。 | BIOS 或核心修正此機型的 EC 喚醒行為；BIOS 或核心更新後檢查。 | 2026-12-15 |
| WA-029 | `amdgpu.dcdebugmask=0x10`：[`hosts/hermes/hardware.nix`](hosts/hermes/hardware.nix) | 此 2880×1800 eDP 面板搭配 Phoenix/Hawk Point 核顯時，Panel Self Refresh（PSR）會造成閃爍與畫面異常（freedesktop.org/drm/amd#3388）。 | 核心或韌體修正此面板的 PSR 問題；核心更新後確認移除參數不再閃爍。 | 2026-12-15 |
| WA-030 | `/var/cache/tuigreet` 的持久化模式設為 `-`：[`modules/desktop/session/greetd.nix`](modules/desktop/session/greetd.nix) | 上游 greetd 模組以 `mode="-"` 產生 tmpfiles 規則；與持久化的 `0750` 規則同路徑但不相容，systemd-tmpfiles 會記錄 duplicate notice。設為 `-` 讓兩條規則相容，目錄沿用上游預設權限。 | 上游 greetd 模組不再產生自己的 tmpfiles 規則，或可直接覆寫該規則時。 | 2026-12-15 |

## Security exceptions

刻意偏離 [AGENTS.md](AGENTS.md) 與 [SECURITY.md](SECURITY.md) 規則的項目，以及須於儲存庫外部處理的缺口。

| 編號 | 內容與位置 | 原因 | 移除條件 | 新增日期 |
|---|---|---|---|---|
| WA-016 | sops 以使用者 SSH 金鑰解密而非 root 專用金鑰，所有機密共用同一組收件人：[`modules/core/sops.nix`](modules/core/sops.nix)、`nix-secrets` 的 `.sops.yaml` | 簡化金鑰管理。 | 整理 `nix-secrets` 時重新檢討。 | 2026-10-22 |
| WA-021 | 擁有者加入 `gamemode` 群組：[`modules/desktop/game/gamemode.nix`](modules/desktop/game/gamemode.nix) | GameMode 調整輔助程式需要此群組權限。 | 停用 GameMode 或其不再需要群組授權。 | 2026-10-22 |
| WA-022 | selene 的 TPM2 金鑰未設 PIN，開機自動解鎖磁碟：[`hosts/selene/storage.nix`](hosts/selene/storage.nix)，登記指令見 [`modules/hardware/disko.nix`](modules/hardware/disko.nix) | 開機免輸入 PIN。風險由三項機制抵銷：Secure Boot 防竄改、greetd 強制帳密登入、Noctalia 睡眠／休眠前鎖定（`[lockscreen].lock_before_suspend` 預設 `true`，於 UI 管理）。 | selene 啟用自動登入或停用睡眠前鎖定時重新檢討。 | 2026-10-23 |
| WA-023 | hermes 的 TPM2 金鑰未設 PIN，開機自動解鎖磁碟：[`hosts/hermes/storage.nix`](hosts/hermes/storage.nix)，登記指令見 [`modules/hardware/disko.nix`](modules/hardware/disko.nix) | 開機免輸入 PIN。風險由三項機制抵銷：Secure Boot 防竄改、greetd 強制帳密登入、Noctalia 睡眠／休眠前鎖定（`[lockscreen].lock_before_suspend` 預設 `true`，於 UI 管理）。 | hermes 啟用自動登入或停用睡眠前鎖定時重新檢討。 | 2026-10-23 |
