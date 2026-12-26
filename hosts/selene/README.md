# Selene

Beelink SER6 Pro VEST 迷你主機，無頭開發伺服器，提供 SSH 遠端開發、Rust 32 GB 記憶體盤建置快取、magpie 閘道及網頁介面（`http://selene.local:3430`）與 `WorkSpace` 的 SMB3 共用（`smb://selene.local/WorkSpace`）。

## 硬體

| 元件 | 規格 | 備註 |
|---|---|---|
| 型號 | Beelink SER6 Pro VEST | BIOS `113`（AMI `5.24`） |
| CPU | AMD Ryzen 7 7735HS | 8 核心 16 執行緒 |
| 記憶體 | 64 GB DDR5 | 約 58 GiB 供系統使用；32 GB zram、32 GB Rust target 記憶體盤 |
| 儲存 | UncertainTruth LX700 2 TB NVMe | LUKS + Btrfs，1G ESP，不設休眠 swapfile |
| 網路 | NetworkManager（`wlp3s0` / `enp2s0`） | 目前以 Wi-Fi 連線（`10.10.10.20/24`） |
| TPM | 有（`/dev/tpm0`） | TPM2 PCR 7 解鎖（無 PIN，見 WA-032） |

## Secure Boot 與磁碟解鎖

以 `lanzaboote` 搭配自產金鑰簽章開機（僅登記自產金鑰，不含 Microsoft 金鑰），並以 TPM2（PCR 7）自動解鎖 LUKS；完整步驟見 [SECURITY.md（Secure Boot）](../../SECURITY.md#secure-boot)。TPM2 失效時須接鍵盤輸入 LUKS 密碼開機後重新登記（未啟用 initrd SSH）。
