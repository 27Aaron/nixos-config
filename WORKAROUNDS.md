# Workarounds

這份清單列出暫時性的權宜做法、版本釘選與已接受的安全例外，每一項都附上移除條件。少了它，上游修好之後，本機的權宜做法還會留在原地，也沒人記得當初為什麼加。

## How to use

- **新增**：在引入權宜做法、釘選或例外的同一個提交裡新增一列，寫上具體的移除條件，並在程式碼旁的註解裡提到編號。
- **移除**：條件達成後，刪除程式碼與該列，並在提交訊息裡提到編號。
- **檢查**：nixpkgs、核心或 BIOS 更新後，重新檢查移除條件依賴它們的各列。

`just check` 會比對兩個方向：程式碼裡的每個編號都要有表格列，每一列也要有移除條件、日期，而且連結的程式碼要提到該編號。`git grep WA-` 可列出每一列與它對應的程式碼。

## Workarounds

| 編號 | 內容與位置 | 原因 | 移除條件 | 新增日期 |
|---|---|---|---|---|
| WA-002 | 休眠後以 `lid_init_state=open` 重新綁定 `acpi-button`：[`hosts/hermes/power.nix`](hosts/hermes/power.nix) | `HibernateMode=shutdown` 會切斷電源，所以打開上蓋不會送出事件，而 `_LID` 會從映像還原成關閉狀態；logind 於是一再重新進入睡眠。 | 移除這個 hook 後，從休眠恢復不再重新進入睡眠。BIOS 或核心更新後檢查。 | 2026-10-22 (#177) |
| WA-003 | 恢復後重新綁定 I2C 觸控板（`UNIW0001`、`i2c_hid_acpi`）：[`hosts/hermes/power.nix`](hosts/hermes/power.nix) | 休眠後觸控板不會重新列舉。 | 不重新綁定，恢復後觸控板也能運作。BIOS 或核心更新後檢查。 | 2026-10-22 (#176) |
| WA-004 | `boot.consoleLogLevel = 3`：[`hosts/hermes/hardware.nix`](hosts/hermes/hardware.nix) | 韌體的 ACPI 錯誤會洗滿開機畫面；它們仍保留在 journal 裡。 | BIOS 更新修好 ACPI 表。 | 2026-10-18 (#148) |
| WA-005 | `programs.ssh.systemd-ssh-proxy.enable = false`：[`modules/core/cli/ssh.nix`](modules/core/cli/ssh.nix) | 被 include 的 systemd drop-in 在 store 裡的擁有者是 `nobody`；OpenSSH 10 因此拒絕整份 `ssh_config`，每個 `ssh` 與 `git` 呼叫都會失敗。 | nixpkgs 或 OpenSSH 不再因這個 include 失敗。 | 2026-10-20 (#164) |
| WA-006 | `~/.ssh/config` 在啟用時複製，而不是由 `home.file` 建立連結：[`modules/core/cli/ssh.nix`](modules/core/cli/ssh.nix) | OpenSSH 10 要求 `~/.ssh/config` 由使用者擁有；Home Manager 的連結指向 root 擁有的 store 檔案。 | Home Manager 或 OpenSSH 接受 store 連結。 | 2026-10-19 (#157) |
| WA-008 | keyd 把 `rightcontrol` 對應到它自己：[`hosts/hermes/keyboard.nix`](hosts/hermes/keyboard.nix) | keyd 預設會把右 Ctrl 併入左 Ctrl。 | keyd 會區分右手的修飾鍵。 | 2026-10-19 (#160) |
| WA-010 | 空的 `tmpfiles.d/lastlog2-tmpfiles.conf`：[`modules/hardware/persistence.nix`](modules/hardware/persistence.nix) | 它的規則與持久化的 `/var/lib/lastlog` 衝突。 | NixOS 或 preservation 不再衝突；確認移除覆寫後開機沒有 tmpfiles 錯誤。 | 2026-10-16 (#125) |
| WA-011 | 空的 `plugdev` 群組：[`modules/hardware/yubikey.nix`](modules/hardware/yubikey.nix) | libfido2 的 udev 規則寫了 `GROUP="plugdev"`，而 NixOS 沒有這個群組；每次開機都會記錄數百則解析錯誤。存取權本來就由 `TAG+="uaccess"` 授予。 | nixpkgs 裡的 libfido2 規則拿掉 `plugdev`。 | 2026-10-20 (#163) |
| WA-024 | 開機與睡眠、休眠恢復後以 `acpi_call` 呼叫 EC 的 `ECRW` 關掉鍵盤背光：[`hosts/hermes/keyboard-backlight.nix`](hosts/hermes/keyboard-backlight.nix) | EC 每次上電都會打開背光。上游的 `uniwill-laptop` 驅動能提供 `kbd_backlight` 裝置，但 NixOS 核心沒有啟用 `CONFIG_X86_PLATFORM_DRIVERS_UNIWILL`，它的 DMI 清單也只有 TUXEDO 的 `GXxHRXx`，不含這張 `WUJIE14-GX4HRXL`。 | NixOS 核心提供 `uniwill-laptop` 且不需 `force` 就能支援這張主機板；屆時改用 `kbd_backlight` 裝置，由 systemd-backlight 記住狀態。核心更新後檢查。 | 2026-10-29 |

## Security exceptions

刻意偏離 [`AGENTS.md`](AGENTS.md) 與 [`SECURITY.md`](SECURITY.md) 規則的地方，以及需要在這個儲存庫以外處理的缺口。

| 編號 | 內容與位置 | 原因 | 移除條件 | 新增日期 |
|---|---|---|---|---|
| WA-016 | sops 以使用者自己的 SSH 金鑰解密，而不是只有 root 能讀的金鑰，而且所有機密共用同一組收件人：[`modules/core/sops.nix`](modules/core/sops.nix)、nix-secrets 的 `.sops.yaml` | 為了簡單而選擇。 | 整理 nix-secrets 時重新檢討。 | 2026-10-22 |
| WA-021 | 擁有者在 `gamemode` 群組裡：[`modules/desktop/game/gamemode.nix`](modules/desktop/game/gamemode.nix) | GameMode 的調整輔助程式需要它。 | 不再使用 GameMode，或它不再需要整個群組的授權。 | 2026-10-22 |
| WA-022 | selene 的 TPM2 金鑰登記時沒有 PIN；磁碟在開機時不需任何秘密就會解鎖：[`hosts/selene/storage.nix`](hosts/selene/storage.nix)，登記指令在 [`modules/hardware/disko.nix`](modules/hardware/disko.nix) | 開機不輸入 PIN。現在有 niri 桌面，tuigreet 仍要密碼、不自動登入；Secure Boot 會讓遭竄改的開機鏈拿不到金鑰。 | 決定改為開機必須輸入 PIN 時。 | 2026-10-23 |
| WA-023 | hermes 的 TPM2 金鑰登記時沒有 PIN；磁碟在開機時不需任何秘密就會解鎖：[`hosts/hermes/storage.nix`](hosts/hermes/storage.nix)，登記指令在 [`modules/hardware/disko.nix`](modules/hardware/disko.nix) | 為了方便而選擇。風險由三點抵銷：Secure Boot 讓遭竄改的開機鏈拿不到金鑰；greetd 要求帳號密碼；Noctalia 在睡眠與休眠前鎖定工作階段（`[lockscreen].lock_before_suspend`，預設為 `true`，在它的 UI 裡設定，不在 Nix 裡）。 | hermes 改回自動登入，或不再於睡眠前鎖定時重新檢討。 | 2026-10-23 |
