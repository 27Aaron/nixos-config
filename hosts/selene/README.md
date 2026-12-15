# Selene

Beelink SER6 Pro VEST 迷你主機，開發與娛樂用，以 Umbriel 桌面登入並提供 SSH 遠端連線。

## 硬體

| 元件 | 規格 |
|---|---|
| 型號 | Beelink SER6 Pro VEST |
| CPU | AMD Ryzen 7 7735HS |
| 記憶體 | 64 GB DDR5 |
| 磁碟 | 2 TB NVMe，UncertainTruth LX700（ESP 1G、LUKS、TPM2 解鎖，含不進快照的 `/games` 子磁碟區） |

## Secure Boot 與磁碟解鎖

以 lanzaboote 搭配自產金鑰簽章開機，步驟見 [SECURITY.md（Secure Boot）](../../SECURITY.md#secure-boot)。

- 出廠韌體即為 Setup Mode（無 PK、KEK、db，保留 dbx），不必在 BIOS 清除金鑰。
- 僅登記自產金鑰（不含 Microsoft 金鑰）：TPM 事件紀錄 125 筆，無 `EV_EFI_BOOT_SERVICES_DRIVER`，開機不載入外部 option ROM。

磁碟以 TPM2 解鎖（PCR 7，無 PIN），開機免輸入密碼或 PIN（例外見 [WORKAROUNDS.md（WA-022）](../../WORKAROUNDS.md#security-exceptions)）。安全性另依賴不自動登入，以及 Noctalia 在睡眠／休眠前鎖定工作階段：`[lockscreen].lock_before_suspend` 預設開啟，此選項由介面管理，不在 Nix 中；關閉它會使 WA-022 的前提失效。

TPM2 失效時（清除 CMOS、重設 BIOS 或更換 Secure Boot 金鑰），須接鍵盤輸入 LUKS 密碼開機後重新登記；本機未啟用 initrd SSH，無法遠端解鎖。
