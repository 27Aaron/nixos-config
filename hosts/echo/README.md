# Echo

斐訊 N1（Amlogic S905D）ARM64 無頭智慧家庭伺服器（執行 Home Assistant），透過 [nixos-phicomm-n1](https://github.com/27Aaron/nixos-phicomm-n1) 提供主線核心、精簡 BCM43455 無線與藍牙韌體及 `extlinux` 開機鏈，並比照全儲存庫採 tmpfs 根目錄與 `preservation` 持久化。

## 硬體

| 元件 | 規格 | 備註 |
|---|---|---|
| 型號 | 斐訊 N1（Amlogic S905D） | 原廠韌體 `V2.19`，鏈式載入主線 `u-boot-n1.bin`（`u-boot.emmc` 隨重建自動同步） |
| CPU | ARM Cortex-A53 四核心 | `aarch64-linux`，啟用 `headless` 模式停用顯示／媒體模組 |
| 記憶體 | 2 GB DDR3 | `cma=16M` 釋放實體記憶體，啟用 1024 MiB zram 與 `systemd-oomd`；根目錄 tmpfs 上限 `512M` |
| 儲存 | 8 GB 內建 eMMC（`/dev/mmcblk1`） | 512 MiB FAT32 `BOOT_EMMC` + ~6.5 GiB Btrfs `NIXOS_ROOT`（`@nix`、`@persistent`、`@tmp`；`/var/lib/hass` 設 `NOCOW` 防 SQLite 碎片） |
| 網路 | 千兆有線（`end0`，序列號持久化 MAC）與 BCM43455 Wi-Fi／藍牙（供 HA BLE 感測器） | 由 NetworkManager 管理；開放 TCP `8123`（Home Assistant）與 `21063`（HomeKit Bridge） |

## 首次切入本設定

原版 `n1-install-emmc` 建立單一頂層 Btrfs 根目錄；切換至本儲存庫的 tmpfs + `preservation` 架構前，須從 USB 開機或在切換前備妥 Btrfs 子磁碟區與金鑰：

1. 在 `NIXOS_ROOT` 建立 `@nix`、`@persistent`、`@tmp` 子磁碟區，並將現有 `/nix` 搬入 `@nix`。
2. 於 `@persistent/home/aaron/.ssh/id_ed25519` 放入此機專用無密語 ed25519 金鑰（`0600`），將公鑰經 `ssh-to-age` 登記至 `nix-secrets` 的 `.sops.yaml` 後執行 `sops updatekeys` 並更新本儲存庫 `secrets` 輸入。
3. 將既有的 NetworkManager Wi-Fi 設定檔複製至 `@persistent/etc/NetworkManager/system-connections/`（目錄 `0700`、檔案 `0600`）。
4. 於 `aarch64-linux` 建置機以 `just deploy echo root@<位址>` 推送並重開機（首次後 SSH 埠切為 `233`）。
