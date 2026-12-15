# Hermes

MECHREVO 無界 14XA（WUJIE 14X Blizzard）筆電，Ryzen 7 8845HS。

## 硬體

| 元件 | 規格 | ID／備註 |
|---|---|---|
| 型號 | MECHREVO WUJIE14XA，主機板 WUJIE14-GX4HRXL | |
| BIOS | N.1.14MRO50（2025-11-13） | 更新方式見下方 |
| CPU | AMD Ryzen 7 8845HS（Phoenix / Hawk Point），8 核心 16 執行緒 | |
| 記憶體 | 32 GB（2 × 16 GB）DDR5-5600，Crucial CT16G56C46S5.C8D | |
| GPU | Radeon 780M（HawkPoint1） | `1002:1900` |
| Wi-Fi | MediaTek MT7922（RZ616），驅動 mt7921e | `14c3:7922` |
| 藍牙 | MT7922 的藍牙部分 | `13d3:3585` |
| 乙太網路 | Motorcomm YT6801，需要 Linux 7.0 以上 | `1f0a:6801` |
| 觸控板 | UNIW0001:00 093A:0255，走 I2C 而非 PS/2 | 休眠恢復後重新綁定，見 `power.nix`（WA-003） |
| 鍵盤背光 | 由 EC 控制，無 `kbd_backlight` 裝置 | 開機與恢復時關閉，見 `keyboard-backlight.nix`（WA-024） |
| 音訊 | Radeon HD Audio、Ryzen HD Audio | `1002:1640`、`1022:15e3` |
| USB4 | 單條 USB-C 線即可輸出影像 | `1022:1669` |
| 儲存 | Crucial P3 Plus NVMe SSD，1 TB（CT1000P3PSSD8） | |
| TPM | 有（`/dev/tpm0`） | |
| 感測器 | k10temp、amdgpu、nvme、BAT0、spd5118 × 2 | |
| 睡眠 | 只有 s2idle，沒有 S3 | 合蓋行為見 `power.nix` |
| 鏡頭 | IR 鏡頭 | `04f2:b7dd` |

## 儲存與服務

- `/games` 是獨立的 Btrfs 子磁碟區，不納入 btrbk 快照；Steam 遊戲庫需在 Steam 設定中加入 `/games`，設定保存在持久化的 `.local/share/Steam`。
- 啟用 Podman：rootful 容器儲存於 `/var/lib/containers`，rootless 容器與自訂網路分別持久化於 `~/.local/share/containers`、`~/.config/containers/networks`；rootful 發布埠由 nftables 封鎖外部連線。

## BIOS

更新程式僅提供 Windows `.EXE`：[下載 N.1.14MRO50](https://driver.mechrevo.com/d.mechrevo.com/driver/MECHREVO2024/WJ14X8845HS/GXxHXxxN114MRO50_CAP.EXE)。來源：[w568w 的 WUJIE 14XA 逆向筆記](https://gist.github.com/w568w/b2fc5f9d1f4dff13efe751abec27b396?permalink_comment_id=6147538#gistcomment-6147538)。

## Secure Boot 與磁碟解鎖

以 lanzaboote 搭配自產金鑰簽章開機，步驟見 [SECURITY.md（Secure Boot）](../../SECURITY.md#secure-boot)。

- 僅登記自產金鑰（不含 Microsoft 金鑰）：TPM 事件紀錄 84 筆，無 `EV_EFI_BOOT_SERVICES_DRIVER`，開機不載入外部 option ROM。
- 日後經 USB4 接外接顯卡，且需在韌體或開機選單輸出畫面時，改用 `sbctl enroll-keys --microsoft` 重新登記；進入 Linux 後顯示不受影響。

磁碟以 TPM2 解鎖（PCR 7，無 PIN），開機免輸入密碼或 PIN（例外見 [WORKAROUNDS.md（WA-023）](../../WORKAROUNDS.md#security-exceptions)）。安全性由以下機制維持：

- Secure Boot：竄改核心或 initrd、關閉 Secure Boot、改由其他裝置開機，都會使簽章失敗或改變 PCR 7，TPM 因而拒絕釋放金鑰。
- 不自動登入：開機停在 tuigreet，須輸入帳號密碼。
- 睡眠前鎖定：Noctalia 的 `[lockscreen].lock_before_suspend` 預設開啟；此選項由介面管理，不在 Nix 中。關閉它會使 WA-023 的前提失效。

LUKS slot 僅含 `0 password` 與 `1 tpm2`。清除 CMOS、重設 BIOS 或更換 Secure Boot 金鑰後，須以 LUKS 密碼開機並重新登記（步驟見 [SECURITY.md](../../SECURITY.md#secure-boot)）。
