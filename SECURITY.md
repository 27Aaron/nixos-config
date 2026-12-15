# Security

本文件記錄安全控制與對應檢查、受信任的 flake 輸入，以及機密與更新作業流程。設定檔中的控制須經[執行期檢查](#runtime-checks)確認實際生效；已接受的例外見 [WORKAROUNDS.md](WORKAROUNDS.md#security-exceptions)。

## Controls and how they are checked

每次 `just check` 皆對所有主機執行 [`tests/`](tests/README.md) 中 [`security.nix`](tests/security.nix) 的全部 eval 案例，控制退化即失敗。

| 控制 | 位置 | 測試 |
|---|---|---|
| Nix 受信任使用者僅限 `root`，daemon 只限 `@wheel`，必須有簽章 | [`modules/core/nix.nix`](modules/core/nix.nix) | `nix-trust`、`daemon-access` |
| 受信任 substituter 與金鑰的清單（`numtide` 只在使用 `llm-agents` 的主機啟用） | [`modules/core/nix.nix`](modules/core/nix.nix)、[`modules/development/agents/default.nix`](modules/development/agents/default.nix) | `nix-caches` |
| sshd：只接受金鑰，除非 `services'.openssh.rootLogin` 否則不允許 root 登入，不允許 X11 轉送 | [`modules/services/network/openssh.nix`](modules/services/network/openssh.nix) | `ssh` |
| 伺服器 profile 預設以 fail2ban 封禁 SSH 失敗，jail 監看實際 sshd 埠；封禁紀錄以 `0700` 持久化 | [`modules/services/fail2ban.nix`](modules/services/fail2ban.nix)、[`modules/profiles/server.nix`](modules/profiles/server.nix) | `ssh-bruteforce`、`private-state` |
| 各主機防火牆對外連接埠與 `extraInputRules` 的清單 | 開啟連接埠的服務 | `firewall` |
| mDNS 只發布主機名稱，不允許使用者程序自行發布服務 | [`modules/services/network/avahi.nix`](modules/services/network/avahi.nix) | `mdns` |
| 設定裡沒有密碼或雜湊；密碼在建立使用者之前解密 | [`modules/core/users.nix`](modules/core/users.nix) | `password-source` |
| sops 只用使用者的 SSH 金鑰解密，沒有金鑰檔 | [`modules/core/sops.nix`](modules/core/sops.nix) | `sops-key` |
| systemd-boot 編輯器關閉（lanzaboote 下也是），使用者不可變更 | [`modules/hardware/boot/`](modules/hardware/boot/)、[`users.nix`](modules/core/users.nix) | `boot-and-accounts` |
| 以 lanzaboote 搭配擁有者自行產生的金鑰做 Secure Boot；金鑰以 `0700` 持久化（hermes、selene） | [`modules/hardware/boot/lanzaboote.nix`](modules/hardware/boot/lanzaboote.nix) | `boot-and-accounts`、`private-state` |
| TPM2 磁碟解鎖只用於 Secure Boot 主機，綁定 PCR 7 | [`modules/hardware/disko.nix`](modules/hardware/disko.nix) | 模組 assertion |
| 核心 sysctl 基準、KSPP 開機參數、禁止載入的模組、保留 user namespace、相容休眠 | [`modules/core/kernel-hardening.nix`](modules/core/kernel-hardening.nix) | `kernel` |
| 編輯器與代理的信任提示保持開啟 | [`modules/desktop/editors/`](modules/desktop/editors/)、[`modules/development/agents/`](modules/development/agents/) | `editor-and-agent-trust` |
| 監控端點只對 tailnet 開放，不對其他網路開放 | [`modules/services/monitoring/node-exporter.nix`](modules/services/monitoring/node-exporter.nix) | `firewall` |
| magpie 的環境金鑰由 sops 以 `0400` 解密；網頁介面只用非特權埠，hydra 對外的 80 由 nftables redirect 轉入 | [`modules/services/magpie.nix`](modules/services/magpie.nix)、[`hosts/hydra/network.nix`](hosts/hydra/network.nix) | `firewall`、`private-state`、`unprivileged-port-start` |
| dsh 網頁介面僅綁定指定位址（selene 為區網），開埠列入防火牆清單；API key 隨 `0700` 的 `~/.dsh` 持久化 | [`modules/development/agents/dsh.nix`](modules/development/agents/dsh.nix) | `firewall`、`private-state` |
| 憑證與歷史紀錄目錄以 `0700` 持久化 | 各模組的 `preservation'.user` 項目 | `private-state` |
| 登入帳號不在 `podman`、`docker` 群組，不開放 `/run/docker.sock` | [`modules/services/podman.nix`](modules/services/podman.nix) | `container-socket` |
| rootful 容器發布的埠不接受外部連線；rootless 的埠受一般防火牆規則管制 | [`modules/services/podman.nix`](modules/services/podman.nix) | 執行期檢查 |
| btrbk 依賴 sudo 期間 `execWheelOnly` 保持關閉 | [`modules/services/storage/btrbk.nix`](modules/services/storage/btrbk.nix) | `btrbk-sudo` |
| 沙箱化的程式只以 nixpak 版本安裝 | [`modules/desktop/nagram.nix`](modules/desktop/nagram.nix)、[`modules/desktop/browsers/`](modules/desktop/browsers/)、[`lib/nixpak/`](lib/nixpak/) | `sandboxed-apps` |
| 沙箱瀏覽器只看到過濾後的 FIDO hidraw 節點；udev 只硬連結 `ID_FIDO_TOKEN=1` 的裝置 | [`modules/desktop/browsers/fido2.nix`](modules/desktop/browsers/fido2.nix)、[`lib/nixpak/fido.nix`](lib/nixpak/fido.nix) | `fido-hidraw` |
| 回收桶清理服務套用 systemd 沙箱，只保留使用者資料的寫入權限 | [`modules/desktop/files/trash.nix`](modules/desktop/files/trash.nix)、[`lib/systemd-hardening.nix`](lib/systemd-hardening.nix) | `trash-hardening` |
| 鍵盤背光服務只保留 `CAP_SYS_MODULE`、module syscall 與可寫的 `/proc/acpi`，其餘套用 systemd 沙箱 | [`hosts/hermes/keyboard-backlight.nix`](hosts/hermes/keyboard-backlight.nix)、[`lib/systemd-hardening.nix`](lib/systemd-hardening.nix) | `keyboard-backlight-hardening` |

同時符合三項條件的程式放入 nixpak 沙箱：第三方來源、處理不受信任內容、不需存取使用者檔案。

瀏覽器沙箱內沒有 1Password 的 native messaging helper；Chrome 與 Firefox 因此使用 standalone 擴充，解鎖後的 vault 會留在瀏覽器沙箱內。1Password 桌面 App 仍可獨立使用，但不參與瀏覽器自動填充。

### Runtime checks

更動安全設定並 switch 或重開機後，執行以下驗證：

```bash
nix config show trusted-users                      # root
nix config show allowed-users                      # @wheel
sudo sshd -T | grep -E '^(permitrootlogin|passwordauthentication) '   # no / no（開啟 rootLogin 的主機為 prohibit-password / no）
sudo fail2ban-client status sshd                     # 伺服器：jail 已啟用且監看 233 埠
sudo nft list chain inet nixos-fw input-allow      # 只有預期的連接埠
sudo nft list chain inet podman-published forward  # 啟用 podman 的主機：有 ct status dnat 的 drop 規則
sudo nft list chain inet magpie-web prerouting    # hydra：tcp/80 redirect 至 3430
systemctl --failed                                 # 沒有失敗的單元
systemctl show trash-empty -p NoNewPrivileges -p PrivateDevices -p ProtectSystem  # true true strict
systemctl show keyboard-backlight-off -p NoNewPrivileges -p ProtectKernelModules -p ProtectKernelTunables -p CapabilityBoundingSet  # true false false CAP_SYS_MODULE
# TPM2 無 PIN 主機：確認 Noctalia 的 [lockscreen].lock_before_suspend 仍為開啟
ls /dev/fido-hidraw/                               # 插上 FIDO 金鑰時應出現 hidrawN
bootctl status | grep 'Secure Boot'                # Secure Boot 主機：enabled (user)
sudo sbctl verify                                  # Secure Boot 主機：每個 stub 都已簽章
```

## Flake inputs

下列輸入皆能影響系統執行內容，提供系統模組的輸入於啟用時以 root 執行。更新時依 [AGENTS.md（Flake lock bumps）](AGENTS.md#flake-lock-bumps) 審查。

| 輸入 | 提供 | 追蹤 |
|---|---|---|
| `nixpkgs` | 系統核心與套件集 | `nixos-unstable` |
| `home-manager` | 使用者環境 | 預設分支 |
| `disko` | NixOS 檔案系統 | 預設分支 |
| `preservation` | NixOS 持久化 | 預設分支 |
| `lanzaboote` | Secure Boot 開機載入程式與簽章工具 | 發行標籤 |
| `sops-nix` | 機密解密 | 預設分支 |
| `llm-agents` | 程式碼代理與受信任快取 | 預設分支 |
| `nagram` | Nagram 桌面版 | 預設分支 |
| `nixpak` | 程式沙箱包裝 | 預設分支 |
| `magpie` | 官方發行的 magpie 二進位 | 預設分支 |
| `nur-packages`、`fonts`、`secrets` | 自維儲存庫 | 預設分支 |

## Secrets

機密放在私人的 nix-secrets 儲存庫，由 sops-nix 在啟用時以各主機的 `~/.ssh/id_ed25519`（ed25519，無密語）解密。

不用 root 編輯機密：

```fish
set -x SOPS_AGE_KEY (ssh-to-age -private-key -i ~/.ssh/id_ed25519)
sops users/hashed-password.yaml
set -e SOPS_AGE_KEY
```

更換主機的金鑰：

1. 以另一個名稱產生新金鑰，並用 `ssh-to-age < new.pub` 印出它的收件人。
2. 在 nix-secrets 裡替換 `.sops.yaml` 中該主機的收件人，並用仍能解密的金鑰對每個檔案執行 `sops updatekeys`。
3. 更新這裡的 `secrets` 輸入，再把新金鑰移到 `~/.ssh/id_ed25519` 並 switch。

## Secure Boot

啟用 `hardware'.lanzaboote` 的主機以 systemd-boot stub 開機，由自產金鑰（`/var/lib/sbctl`，`0700` 持久化）簽章。金鑰登記到韌體前，每一步皆可切回 `hardware'.systemd-boot` 復原。

1. 在首次 switch 前建立金鑰並複製到持久化磁碟區，避免空的 `/persistent/var/lib/sbctl` bind mount 覆蓋新建金鑰：

   ```bash
   sudo nix shell nixpkgs#sbctl -c sbctl create-keys
   sudo cp -a /var/lib/sbctl /persistent/var/lib/
   sudo chmod 700 /persistent/var/lib/sbctl
   sudo ls /var/lib/sbctl/keys /persistent/var/lib/sbctl/keys   # 兩邊都有 PK、KEK 與 db
   ```

2. 以 `hardware'.lanzaboote` 取代 `hardware'.systemd-boot` 並執行 `just switch`。確認 `sudo sbctl verify` 中除 `/boot/EFI/nixos/` 的核心與 initrd 外皆已簽章。

   接著刪除舊 systemd-boot 項目（lanzaboote 不再維護，且會啟動未簽章核心；`/boot` 僅 root 可讀，須在 root shell 展開萬用字元）：

   ```bash
   sudo sh -c 'rm -v /boot/loader/entries/nixos-*.conf'
   sudo bootctl list | grep source   # 只剩 /boot/EFI/Linux/nixos-generation-*.efi
   ```

3. 在 Secure Boot 關閉狀態下重開機一次，確認能正常開機且 `/var/lib/sbctl/keys` 保留。
4. 在韌體中設定韌體密碼並清除平臺金鑰，使 Secure Boot 進入 Setup Mode（如 *Reset To Setup Mode* 或 *Delete PK*）。勿清除全部 Secure Boot 變數，以免一併刪除撤銷清單（dbx）。
5. 回到 NixOS，確認 `sudo sbctl status` 顯示 `Setup Mode: ✗ Enabled` 後執行 `sudo sbctl enroll-keys`。重開機離開 Setup Mode（必要時於韌體開啟 Secure Boot），確認 `bootctl status` 顯示 `Secure Boot: enabled (user)`。

若主機須啟動 Microsoft 簽章媒體或韌體會載入 option ROM（由 Microsoft 金鑰簽章），`enroll-keys` 須加 `--microsoft`。可由 TPM 事件紀錄檢查 option ROM（每筆對應 `EV_EFI_BOOT_SERVICES_DRIVER`）：第一個指令計數該事件，第二個計數總事件以確認紀錄可讀；後者非零且前者為零即無 option ROM。

```bash
sudo nix shell nixpkgs#tpm2-tools -c sh -c 'tpm2_eventlog /sys/kernel/security/tpm0/binary_bios_measurements' | grep -c EV_EFI_BOOT_SERVICES_DRIVER
sudo nix shell nixpkgs#tpm2-tools -c sh -c 'tpm2_eventlog /sys/kernel/security/tpm0/binary_bios_measurements' | grep -c EventType
```

啟用 Secure Boot 後，設有 `hardware'.disko.luks.tpm2` 的主機可登記 TPM2 解鎖。金鑰僅綁定 PCR 7（記錄 Secure Boot 狀態與驗證憑證），系統更新後不需重新登記：

```bash
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/disk/by-partlabel/disk-main-luks
```

未加 `--tpm2-with-pin=yes` 時，磁碟開機即自動解鎖。此類主機不得自動登入（eval 測試 `tpm2-unlock` 檢查），睡眠與休眠前須鎖定工作階段，並登記於 [WORKAROUNDS.md（Security exceptions）](WORKAROUNDS.md#security-exceptions)。Noctalia 的 `[lockscreen].lock_before_suspend` 由介面管理，不在 Nix 宣告中，更新後須於執行期確認仍為開啟。

initrd 依序嘗試 TPM2、FIDO2 與密碼。更換 Secure Boot 金鑰會改變 PCR 7，須加 `--wipe-slot=tpm2` 重新登記。保留密碼 slot 作為備援。

NixOS 安裝映像未以自產金鑰簽章，救援前先於韌體關閉 Secure Boot。若因安裝中斷導致簽章失敗，見 [lanzaboote 疑難排解指南](https://github.com/nix-community/lanzaboote/blob/v1.2.0/docs/explanation/troubleshooting.md)。

## Updating

1. 更新輸入（`just update` 或 `just update-input <name>`），依 [AGENTS.md（Flake lock bumps）](AGENTS.md#flake-lock-bumps) 審查變更。
2. 確認 `just check` 通過，並檢視 `just build` 輸出的套件差異。
3. 執行 `just switch`。若 `readlink -f /run/booted-system/kernel` 與 `readlink -f /nix/var/nix/profiles/system/kernel` 不同，重開機以載入新核心與 initrd。
4. 異常時透過開機選單或 `nixos-rebuild switch --rollback` 回滾。

至少每週檢查一次更新；使用中套件出現已知遭利用漏洞時立即處理。來源：[NixOS 安全公告](https://github.com/NixOS/nixpkgs/security/advisories)、[CISA KEV 目錄](https://www.cisa.gov/known-exploited-vulnerabilities-catalog)。

## If compromise is suspected

1. 中斷網路連線。
2. 從另一臺受信任主機輪替該機持有的憑證：帳號密碼、SSH 金鑰（自 [`vars/`](vars/) 與 GitHub 移除舊公鑰）、權杖，以及該機可解密的 nix-secrets 機密。
3. 以本 flake 重新安裝，僅還原經驗證的資料。清理執行中系統或回滾世代均無法排除入侵。
