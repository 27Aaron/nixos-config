# Hermes

MECHREVO 無界 14XA（WUJIE14XA）筆電，AMD Ryzen 7 8845HS。採磁碟加密、Secure Boot 與電源管理，桌面環境使用 Niri 與 iNiR（SDDM `ii-pixel` 登入畫面、Material 家族）。

## 硬體

| 元件 | 規格 | 備註 |
|---|---|---|
| 型號 | MECHREVO WUJIE14XA（主機板 WUJIE14-GX4HRXL） | BIOS `N.1.14MRO50` |
| CPU | AMD Ryzen 7 8845HS，8 核心 16 執行緒 | |
| 記憶體 | 32 GB | 約 29 GiB 供系統使用，其餘保留給核顯 |
| GPU | AMD Radeon 780M（HawkPoint1） | `1002:1900`，`amdgpu` |
| Wi-Fi | MediaTek MT7922（802.11ax） | `14c3:7922`，`mt7921e` |
| 乙太網路 | Motorcomm YT6801 Gigabit Ethernet | `1f0a:6801`，需 Linux 7.0 以上 |
| 儲存 | Crucial P3 Plus 1 TB NVMe（`CT1000P3PSSD8`） | LUKS + Btrfs，1G ESP，32769M swapfile |
| TPM | 有（`/dev/tpm0`） | TPM2 PCR 7 解鎖（無 PIN，見 WA-032） |
| 睡眠 | 僅支援 `s2idle`（無 S3） | 電池合蓋先睡眠 1 小時後休眠，接電維持睡眠 |

## Secure Boot 與磁碟解鎖

以 `lanzaboote` 搭配自產金鑰簽章開機，並於啟用 Secure Boot 後登記 TPM2（PCR 7）解鎖，完整步驟見 [SECURITY.md（Secure Boot）](../../SECURITY.md#secure-boot)。
