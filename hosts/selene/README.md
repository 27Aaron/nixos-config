# selene

Beelink SER6 Pro VEST 迷你主機，開發與娛樂用，本機以 niri 桌面登入並提供 SSH 遠端連線。

## 硬體

| 項目 | 規格 |
|---|---|
| 型號 | Beelink SER6 Pro VEST |
| CPU | AMD Ryzen 7 7735HS |
| 記憶體 | 64 GB DDR5 |
| 磁碟 | 2 TB NVMe，UncertainTruth LX700（ESP 1G、LUKS、TPM2 解鎖，含不進快照的 `/games` 子磁碟區） |

## Secure Boot 與磁碟解鎖

以 lanzaboote 搭配自產金鑰簽章開機，設定步驟見 [SECURITY.md（Secure Boot）](../../SECURITY.md#secure-boot)。

- 出廠韌體即處於 Setup Mode（無 PK、KEK、db，保留 dbx），不必於 BIOS 清除金鑰。
- 僅登記自產金鑰（不含 Microsoft 金鑰）：TPM 事件紀錄共 125 筆，無 `EV_EFI_BOOT_SERVICES_DRIVER`，開機不載入外部 option ROM；內顯 GOP 內建於 BIOS。

磁碟以 TPM2 解鎖（綁定 PCR 7，無 PIN），開機免輸入密碼或 PIN（例外紀錄見 [WORKAROUNDS.md（WA-022）](../../WORKAROUNDS.md#security-exceptions)）。

TPM2 失效時（清除 CMOS、重設 BIOS 或更換 Secure Boot 金鑰），須接鍵盤輸入 LUKS 密碼開機後重新登記；本機未啟用 initrd SSH，無法遠端解鎖。
