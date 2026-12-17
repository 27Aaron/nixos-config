# Security

本文件記錄安全控制與對應檢查、受信任的 flake 輸入，以及機密與更新作業流程。設定檔中的控制須經[執行期檢查](#runtime-checks)確認實際生效；已接受的例外見 [WORKAROUNDS.md](WORKAROUNDS.md#security-exceptions)。

## Controls and how they are checked

每次 `just check` 皆對所有主機執行 [`tests/`](tests/README.md) 中 [`security.nix`](tests/security.nix) 的全部 eval 案例，控制退化即失敗。

| 控制 | 位置 | 測試 |
|---|---|---|
| Nix 受信任使用者僅限 `root`，daemon 只限 `@wheel`，必須有簽章 | [`modules/core/nix.nix`](modules/core/nix.nix) | `nix-trust`、`daemon-access` |
| 受信任 substituter 與金鑰的清單（僅限官方 `cache.nixos.org`） | [`modules/core/nix.nix`](modules/core/nix.nix) | `nix-caches` |
| sshd：只接受金鑰，除非 `services'.openssh.rootLogin` 否則不允許 root 登入，不允許 X11 轉送 | [`modules/services/network/openssh.nix`](modules/services/network/openssh.nix) | `ssh` |
| 遠端部署主機（server profile 或 `services'.openssh.rootLogin`）預設以 fail2ban 封禁 SSH 失敗（含公鑰探測與 preauth 濫用），jail 監看實際 sshd 埠；封禁紀錄以 `0700` 持久化 | [`modules/services/fail2ban.nix`](modules/services/fail2ban.nix)、[`modules/services/network/openssh.nix`](modules/services/network/openssh.nix)、[`modules/profiles/server.nix`](modules/profiles/server.nix) | `ssh-bruteforce`、`private-state` |
| 各主機防火牆對外連接埠、`extraInputRules` / `extraForwardRules` 與自訂 `nftables.tables` 的清單 | 開啟連接埠的服務 | `firewall` |
| mDNS 只發布主機名稱，不允許使用者程序自行發布服務 | [`modules/services/network/avahi.nix`](modules/services/network/avahi.nix) | `mdns` |
| 設定裡沒有密碼或雜湊；密碼在建立使用者之前解密 | [`modules/core/users.nix`](modules/core/users.nix) | `password-source` |
| sops 只用使用者的 SSH 金鑰解密，沒有金鑰檔 | [`modules/core/sops.nix`](modules/core/sops.nix) | `sops-key` |
| 開機載入程式設定與不可變使用者帳號檢查（GRUB 編輯器例外見 WA-026） | [`modules/hardware/boot/grub.nix`](modules/hardware/boot/grub.nix)、[`users.nix`](modules/core/users.nix) | `boot-and-accounts`、`bootloader` |
| 核心 sysctl 基準（含停用 `kexec_load` 與 ICMP redirects）、KSPP 開機參數、禁止載入的模組、保留 user namespace | [`modules/core/kernel.nix`](modules/core/kernel.nix) | `kernel` |
| 禁止以 shell 別名略過 AI 代理的權限提示 | [`modules/development/agents/`](modules/development/agents/) | `agent-trust` |
| magpie 的環境金鑰由 sops 以 `0400` 解密；網頁介面只用非特權埠，hydra 對外的 80 由 nftables redirect 轉入 | [`modules/services/magpie.nix`](modules/services/magpie.nix)、[`hosts/hydra/network.nix`](hosts/hydra/network.nix) | `firewall`、`private-state`、`unprivileged-port-start` |
| 憑證與私鑰檔案、歷史紀錄目錄以 `0700` / `0600` 持久化，服務的 systemd `StateDirectoryMode`／`ConfigurationDirectoryMode` 不會在啟動時放寬 | 各模組的 `preservation'` 項目與 `systemd.services.*.serviceConfig.{State,Configuration}DirectoryMode` | `private-state`、`state-directory-modes` |

### Runtime checks

更動安全設定並 switch 或重開機後，執行以下驗證：

```bash
nix config show trusted-users                      # root
nix config show allowed-users                      # @wheel
sudo sshd -T | grep -E '^(permitrootlogin|passwordauthentication) '   # no / no（開啟 rootLogin 的主機為 prohibit-password / no）
sudo fail2ban-client status sshd                     # 遠端部署主機：jail 已啟用且監看 233 埠
sudo nft list chain inet nixos-fw input-allow      # 只有預期的連接埠
sudo nft list table inet magpie-web    # hydra：tcp/80 轉至 3430（prerouting redirect 與 output dnat）
systemctl --failed                                 # 沒有失敗的單元
```

## Flake inputs

下列輸入皆能影響系統執行內容，提供系統模組的輸入於啟用時以 root 執行。更新時依 [AGENTS.md（Flake lock bumps）](AGENTS.md#flake-lock-bumps) 審查。

| 輸入 | 提供 | 追蹤 |
|---|---|---|
| `nixpkgs` | 系統核心與套件集 | `nixos-unstable` |
| `home-manager` | 使用者環境 | 預設分支 |
| `disko` | NixOS 檔案系統 | 預設分支 |
| `preservation` | NixOS 持久化 | 預設分支 |
| `sops-nix` | 機密解密 | 預設分支 |
| `llm-agents` | 程式碼代理套件 | 預設分支 |
| `magpie` | 官方發行的 magpie 二進位 | 預設分支 |
| `secrets` | 自維儲存庫 | 預設分支 |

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
