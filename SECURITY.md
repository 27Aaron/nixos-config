# Security

這份文件說明這套設定如何保持安全：強制執行哪些控制、如何檢查、信任哪些 flake 輸入，以及機密、更新與事件處理流程。Nix 裡寫了某項控制，不代表它在執行中的機器上真的生效，要靠[執行期檢查](#runtime-checks)證明。已接受的例外記錄在 [WORKAROUNDS.md](WORKAROUNDS.md#security-exceptions)。

## Controls and how they are checked

[`tests/`](tests/README.md) 的 eval 測試隨每次 `just check` 執行，控制一旦退化，檢查就會失敗。每臺主機都會執行 [`security.nix`](tests/security.nix) 的所有案例。

| 控制 | 位置 | 測試 |
|---|---|---|
| 沒有 Nix 受信任使用者，daemon 只限 `@wheel`，必須有簽章 | [`modules/core/nix.nix`](modules/core/nix.nix) | `nix-trust`、`daemon-access` |
| 受信任 substituter 與金鑰的清單 | [`modules/core/nix.nix`](modules/core/nix.nix) | `nix-caches` |
| sshd：只接受金鑰，除非 `services'.openssh.rootLogin` 否則不允許 root 登入，不允許 X11 轉送 | [`modules/services/network/openssh.nix`](modules/services/network/openssh.nix) | `ssh` |
| 各主機防火牆對外連接埠與 `extraInputRules` 的清單 | 開啟連接埠的服務 | `firewall` |
| 設定裡沒有密碼或雜湊；密碼在建立使用者之前解密 | [`modules/core/users.nix`](modules/core/users.nix) | `password-source` |
| sops 只用使用者的 SSH 金鑰解密，沒有金鑰檔 | [`modules/core/sops.nix`](modules/core/sops.nix) | `sops-key` |
| systemd-boot 編輯器關閉（lanzaboote 下也是），使用者不可變更 | [`modules/hardware/boot/`](modules/hardware/boot/)、[`users.nix`](modules/core/users.nix) | `boot-and-accounts` |
| 以 lanzaboote 搭配擁有者自行產生的金鑰做 Secure Boot；金鑰以 `0700` 持久化（hermes、selene） | [`modules/hardware/boot/lanzaboote.nix`](modules/hardware/boot/lanzaboote.nix) | `boot-and-accounts`、`private-state` |
| TPM2 磁碟解鎖只用於 Secure Boot 主機，綁定 PCR 7 | [`modules/hardware/disko.nix`](modules/hardware/disko.nix) | 模組 assertion |
| lanzaboote 開機計數：三次未到 multi-user 就退回上一代 | [`modules/hardware/boot/lanzaboote.nix`](modules/hardware/boot/lanzaboote.nix) | `boot-counting` |
| 核心 sysctl 基準、禁止載入的模組、保留 user namespace、相容休眠 | [`modules/core/kernel-hardening.nix`](modules/core/kernel-hardening.nix) | `kernel` |
| 編輯器與代理的信任提示保持開啟 | [`modules/desktop/editors/`](modules/desktop/editors/)、[`modules/development/agents/`](modules/development/agents/) | `editor-and-agent-trust` |
| 監控端點只對 tailnet 開放，不對其他網路開放 | [`modules/services/monitoring/node-exporter.nix`](modules/services/monitoring/node-exporter.nix) | `firewall` |
| magpie 的環境金鑰由 sops 以 `0400` 解密，網頁介面開的埠列入防火牆清單 | [`modules/services/magpie.nix`](modules/services/magpie.nix) | `firewall`、`private-state` |
| dsh 網頁介面只綁指定的具體位址（selene 綁區網），開的埠列入防火牆清單；API key 留在 `~/.dsh/.credentials.yaml`，與 `0700` 的 `.dsh` 一起持久化 | [`modules/development/agents/dsh.nix`](modules/development/agents/dsh.nix) | `firewall`、`private-state` |
| 憑證與歷史紀錄目錄以 `0700` 持久化 | 各模組的 `preservation'.user` 項目 | `private-state` |
| 登入帳號不在 `podman`、`docker` 群組，不開放 `/run/docker.sock` | [`modules/services/podman.nix`](modules/services/podman.nix) | `container-socket` |
| rootful 容器發布的埠不接受外部連線；rootless 的埠受一般防火牆規則管制 | [`modules/services/podman.nix`](modules/services/podman.nix) | 執行期檢查 |
| btrbk 依賴 sudo 期間 `execWheelOnly` 保持關閉 | [`modules/services/storage/btrbk.nix`](modules/services/storage/btrbk.nix) | `btrbk-sudo` |
| 沙箱化的程式只以 nixpak 版本安裝 | [`modules/desktop/nagram.nix`](modules/desktop/nagram.nix)、[`lib/nixpak/`](lib/nixpak/) | `sandboxed-apps` |
| Firefox 以 nixpak 沙箱執行，只寫 profile、快取與 Downloads（尚未支援 native messaging） | [`modules/desktop/browsers/firefox.nix`](modules/desktop/browsers/firefox.nix)、[`lib/nixpak/firefox.nix`](lib/nixpak/firefox.nix) | `sandboxed-apps`、`nixpak` 測試 |
| Google Chrome 以 nixpak 沙箱執行，只寫 profile、快取、NSS 憑證庫與 Downloads（尚未支援 native messaging） | [`modules/desktop/browsers/chrome.nix`](modules/desktop/browsers/chrome.nix)、[`lib/nixpak/google-chrome.nix`](lib/nixpak/google-chrome.nix) | `sandboxed-apps`、`nixpak` 測試 |
| 沙箱瀏覽器只看到過濾後的 FIDO hidraw 節點；udev 只硬連結 `ID_FIDO_TOKEN=1` 的裝置 | [`modules/desktop/browsers/fido2.nix`](modules/desktop/browsers/fido2.nix)、[`lib/nixpak/fido.nix`](lib/nixpak/fido.nix) | `fido-hidraw`、`nixpak` 測試 |
| 沙箱只綁個別 socket，不綁整個 `$XDG_RUNTIME_DIR`，也不放行 systemd 使用者管理器 | [`lib/nixpak/`](lib/nixpak/) | `sandbox-policy` |
| 回收桶清理服務套用 systemd 沙箱，只保留使用者資料的寫入權限 | [`modules/desktop/files/trash.nix`](modules/desktop/files/trash.nix)、[`lib/systemd-hardening.nix`](lib/systemd-hardening.nix) | `trash-hardening` |
| 鍵盤背光服務只保留 `CAP_SYS_MODULE`、module syscall 與可寫的 `/proc/acpi`，其餘套用 systemd 沙箱 | [`hosts/hermes/keyboard-backlight.nix`](hosts/hermes/keyboard-backlight.nix)、[`lib/systemd-hardening.nix`](lib/systemd-hardening.nix) | `keyboard-backlight-hardening` |
| magpie 使用者服務只寫自己的設定、快取與狀態目錄，保留網路 | [`modules/services/magpie.nix`](modules/services/magpie.nix)、[`lib/systemd-hardening.nix`](lib/systemd-hardening.nix) | `magpie-hardening` |
| dsh 網頁服務套用 systemd 沙箱，只寫 `~/.dsh`，保留網路；Node/V8 關閉 W^X 限制 | [`modules/development/agents/dsh.nix`](modules/development/agents/dsh.nix)、[`lib/systemd-hardening.nix`](lib/systemd-hardening.nix) | `dsh-web-hardening` |
| 所有 flake 輸入共用根 nixpkgs，輸入清單固定 | [`flake.nix`](flake.nix)、[`flake.lock`](flake.lock) | `flake-inputs` |

程式同時符合三點時就放進 nixpak 沙箱：來自第三方、處理不受信任的內容、不需要使用者的檔案。

### Runtime checks

牽涉安全設定的 switch 或重開機之後，執行這些檢查：

```bash
nix config show trusted-users                      # root
nix config show allowed-users                      # @wheel
sudo sshd -T | grep -E '^(permitrootlogin|passwordauthentication) '   # no / no
sudo nft list chain inet nixos-fw input-allow      # 只有預期的連接埠
sudo nft list chain inet podman-published forward  # 啟用 podman 的主機：有 ct status dnat 的 drop 規則
systemctl --failed                                 # 沒有失敗的單元
systemctl show trash-empty -p NoNewPrivileges -p PrivateDevices -p ProtectSystem  # true true strict
systemctl show keyboard-backlight-off -p NoNewPrivileges -p ProtectKernelModules -p ProtectKernelTunables -p CapabilityBoundingSet  # true false false CAP_SYS_MODULE
systemctl --user show magpie -p NoNewPrivileges -p ProtectSystem -p ProtectHome  # true strict read-only
systemctl --user show dsh-web -p NoNewPrivileges -p ProtectSystem -p ProtectHome -p MemoryDenyWriteExecute  # true strict read-only no
ls /dev/fido-hidraw/                               # 插上 FIDO 金鑰時應出現 hidrawN
bootctl status | grep 'Secure Boot'                # Secure Boot 主機：enabled (user)
sudo sbctl verify                                  # Secure Boot 主機：每個 stub 都已簽章
```

## Flake inputs

下列每個輸入都能改變機器上執行的內容；提供系統模組的輸入還會在啟用時以 root 執行。更新時要當成供應鏈事件審查，流程見 [`AGENTS.md` 的〈Flake lock bumps〉](AGENTS.md#flake-lock-bumps)。

| 輸入 | 提供 | 追蹤 |
|---|---|---|
| `nixpkgs` | 所有東西 | `nixos-unstable` |
| `home-manager` | 使用者環境 | 預設分支 |
| `disko` | NixOS 檔案系統 | 預設分支 |
| `preservation` | NixOS 持久化 | 預設分支 |
| `lanzaboote` | Secure Boot 開機載入程式與簽章工具 | 發行標籤 |
| `sops-nix` | 機密解密 | 預設分支 |
| `llm-agents` | 程式碼代理；受信任快取 | 預設分支 |
| `nagram` | Nagram 桌面版 | 預設分支 |
| `nixpak` | 程式沙箱包裝 | 預設分支 |
| `magpie` | 官方發行的 magpie 二進位 | 預設分支 |
| `nur-packages`、`fonts`、`secrets` | 擁有者自己的儲存庫 | 預設分支 |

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

啟用 `hardware'.lanzaboote` 的主機以 systemd-boot stub 開機，stub 以擁有者自行產生的金鑰簽章；金鑰存放在 `/var/lib/sbctl`，以 `0700` 持久化。依下列順序設定主機。金鑰登記到韌體之前，每一步都能切回 `hardware'.systemd-boot` 復原。

1. 建立金鑰，複製到持久化磁碟區。這一步必須在第一次 switch 之前完成：preservation 會把 `/persistent/var/lib/sbctl` bind mount 到 `/var/lib/sbctl`，空的持久化副本會蓋掉剛建立的金鑰。

   ```bash
   sudo nix shell nixpkgs#sbctl -c sbctl create-keys
   sudo cp -a /var/lib/sbctl /persistent/var/lib/
   sudo chmod 700 /persistent/var/lib/sbctl
   sudo ls /var/lib/sbctl/keys /persistent/var/lib/sbctl/keys   # 兩邊都有 PK、KEK 與 db
   ```

2. 以 `hardware'.lanzaboote` 取代 `hardware'.systemd-boot`，執行 `just switch`。接著執行 `sudo sbctl verify`：除了 `/boot/EFI/nixos/` 底下的核心與 initrd，每個檔案都必須已簽章。

   然後移除原本 systemd-boot 留下的項目：lanzaboote 不會再更新它們，而它們會啟動未簽章的核心。`/boot` 只有 root 能讀，萬用字元要在 root shell 裡展開：

   ```bash
   sudo sh -c 'rm -v /boot/loader/entries/nixos-*.conf'
   sudo bootctl list | grep source   # 只剩 /boot/EFI/Linux/nixos-generation-*.efi
   ```

3. 在 Secure Boot 仍關閉的狀態下重開機一次，確認主機能開機，而且 `/var/lib/sbctl/keys` 還在。
4. 在韌體裡設定密碼，並清除平臺金鑰，讓 Secure Boot 進入 Setup Mode（選項名稱類似 *Reset To Setup Mode* 或 *Delete PK*）。不要清除全部 Secure Boot 變數，那會連撤銷清單（dbx）一起刪掉。
5. 回到 NixOS，確認 `sudo sbctl status` 顯示 `Setup Mode: ✗ Enabled` 之後，以 `sudo sbctl enroll-keys` 登記金鑰。許多韌體要到下次開機才會離開 Setup Mode，所以接著重開機；Secure Boot 若關閉，就在韌體裡打開，然後確認 `bootctl status` 顯示 `Secure Boot: enabled (user)`。

主機若必須能啟動 Microsoft 簽章的媒體，或韌體會載入 option ROM（這些 ROM 以 Microsoft 的金鑰簽章，少了這把金鑰就會被拒絕），`enroll-keys` 要加上 `--microsoft`。韌體是否載入 option ROM，看 TPM 事件紀錄就知道：每個 option ROM 都會記成一筆 `EV_EFI_BOOT_SERVICES_DRIVER` 事件。第一個指令計算這類事件，第二個計算全部事件，用來確認紀錄確實讀得到；後者不為零而前者為零，就表示沒有 option ROM。

```bash
sudo nix shell nixpkgs#tpm2-tools -c sh -c 'tpm2_eventlog /sys/kernel/security/tpm0/binary_bios_measurements' | grep -c EV_EFI_BOOT_SERVICES_DRIVER
sudo nix shell nixpkgs#tpm2-tools -c sh -c 'tpm2_eventlog /sys/kernel/security/tpm0/binary_bios_measurements' | grep -c EventType
```

Secure Boot 開啟後，啟用 `hardware'.disko.luks.tpm2` 的主機就能以 TPM 解鎖磁碟。金鑰只綁定 PCR 7，這個暫存器記錄 Secure Boot 狀態與驗證開機載入程式所用的憑證，所以系統更新後不必重新登記：

```bash
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/disk/by-partlabel/disk-main-luks
```

未加上 `--tpm2-with-pin=yes` 時，磁碟開機不需任何秘密就會解鎖。這種主機不能自動登入，睡眠與休眠前必須鎖定工作階段，並且要記錄在 [`WORKAROUNDS.md` 的〈Security exceptions〉](WORKAROUNDS.md#security-exceptions)。

initrd 依序嘗試 TPM2、FIDO2，最後才是密碼。更換 Secure Boot 金鑰會改變 PCR 7，這時加上 `--wipe-slot=tpm2` 重新登記。密碼 slot 要保留作為備援。

NixOS 安裝程式沒有用這些金鑰簽章，要用它救援時，先在韌體裡關閉 Secure Boot 再開機。安裝中斷而導致簽章檢查失敗的主機，見 [lanzaboote 的疑難排解指南](https://github.com/nix-community/lanzaboote/blob/v1.2.0/docs/explanation/troubleshooting.md)。

## Updating

1. 更新輸入（`just update` 或 `just update-input <name>`），並依 [`AGENTS.md` 的〈Flake lock bumps〉](AGENTS.md#flake-lock-bumps)審查變更。
2. `just check` 必須通過。`just build` 會印出與執行中系統的套件差異，讀過再繼續。
3. `just switch`。NixOS 上核心或 initrd 有變動時要重開機：`readlink -f /run/booted-system/kernel` 與 `readlink -f /nix/var/nix/profiles/system/kernel` 不同就表示需要重開機。
4. 出問題就回滾：用開機選單或 `nixos-rebuild switch --rollback`。

至少每週檢查一次更新；使用中的套件受已遭實際利用的漏洞影響時，立即檢查。來源：[NixOS 安全公告](https://github.com/NixOS/nixpkgs/security/advisories)、[CISA 已知遭利用漏洞目錄](https://www.cisa.gov/known-exploited-vulnerabilities-catalog)。

## If compromise is suspected

1. 中斷網路連線。
2. 在另一臺受信任的機器上，輪替這臺主機持有的項目：帳號密碼、SSH 金鑰（從 [`vars/`](vars/) 與 GitHub 移除舊公鑰）、權杖，以及這臺主機能解密的 nix-secrets 機密。
3. 從這個 flake 重新安裝，只複製回檢查過的資料。清理執行中的系統或切回較舊的世代，都無法復原入侵。
