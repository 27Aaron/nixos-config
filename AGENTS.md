# Agent Instructions

本儲存庫管理 NixOS 主機的 Nix flake。根目錄為 tmpfs，每次開機清空；僅登記至 [preservation](https://github.com/nix-community/preservation) 的狀態保留在 Btrfs 磁碟區上（實體機以 LUKS 加密，KVM 虛擬機不加密）。設定維持宣告式、可組合，並於部署前通過求值驗證。

## Repository layout

| 路徑 | 內容 |
|---|---|
| [`flake.nix`](flake.nix) | 輸入與輸出 |
| [`lib/`](lib/) | 模組收集器與共用 nixpak 沙箱模組 |
| [`hosts/`](hosts/) | 各主機目錄（自動探索） |
| [`modules/`](modules/) | 依用途分類的可重用模組 |
| [`modules/core/`](modules/core/) | 全主機固定啟用的基礎模組（含 shell、Git 等日常 CLI） |
| [`modules/hardware/`](modules/hardware/)、[`modules/services/`](modules/services/) | 硬體與系統服務模組（可開關，伺服器亦適用） |
| [`modules/development/`](modules/development/) | 開發環境、工具鏈與 AI agent（可開關，桌面與伺服器皆適用） |
| [`modules/desktop/`](modules/desktop/) | 桌面專用模組（可開關） |
| [`modules/profiles/`](modules/profiles/) | 以 `lib.mkDefault` 組合的主機角色預設（可開關） |
| [`tests/`](tests/) | `just check` 執行的 eval 測試 |
| [`vars/`](vars/) | 共用的非機密值 |
| [`SECURITY.md`](SECURITY.md) | 安全控制與對應測試、flake 輸入、機密與更新流程 |
| [`WORKAROUNDS.md`](WORKAROUNDS.md) | 暫時性權宜做法、版本釘選與安全例外 |

`hosts/`、各主機目錄、`modules/` 與 `tests/` 均附有 `README.md` 說明放置規則；新增檔案前先閱讀，變更造成過時時同步更新。

## Host discovery

每個 `hosts/<name>/default.nix` 自動對應 `nixosConfigurations.<name>`，並以 `hostName` 傳入目錄名稱。`default.nix` 僅放功能開關、時區與 `stateVersion`，單機硬體設定依主題拆成同目錄其他檔案；多機共用的設定移至 [`modules/`](modules/)。

## Module conventions

- 模組由 [`lib/default.nix`](lib/default.nix) 的 `listModules` 自動收集；含 `default.nix` 的子目錄只透過該檔載入。
- 模組置於可運作的最通用層級，順序見 [`modules/README.md`](modules/README.md)。
- 所有模組皆為 NixOS 模組。使用者設定透過 `hm'`（`home-manager.users.<使用者>` 別名）與 `user'`（`users.users.<使用者>` 別名）寫在同一檔案，與系統設定及持久化集中管理，不另拆 Home Manager 模組。
- `core/` 下的模組一律生效，不設 `enable` 選項；其餘模組預設關閉，命名空間與 `enable` 開關比照相鄰模組。
- 單檔只負責一個程式或主題；過大時改為以 `default.nix` 為入口的目錄。

## Persistence

- 根目錄為 tmpfs，未登記路徑重開機即遺失。系統狀態登記於 `preservation'.os`、家目錄狀態登記於 `preservation'.user`，由 [`modules/hardware/persistence.nix`](modules/hardware/persistence.nix) 在 `hardware'.persistence.enable` 為真時統一轉送；各模組不必再包 `lib.mkIf config.hardware'.persistence.enable`。
- 狀態在產生它的模組內登記。`~/.cache` 不整體持久化，僅列出需保留的快取。
- 含憑證、工作階段、金鑰或歷史紀錄的目錄須設 `mode = "0700"`（preservation 預設為 `0755`，且每次開機重新套用）。
- 服務可能由上游模組啟用時，依最終狀態（如 `config.hardware.bluetooth.enable`）決定是否持久化，而非依本模組開關。
- 先寫暫存檔再以 `rename()` 覆寫的程式（如 logrotate、zsh）在單檔 bind mount 上會報 `EBUSY`，改為持久化上層目錄。
- machine-id 採 bind mount 並抑制 `systemd-machine-id-commit.service`，勿混用 symlink 做法的 commit 覆寫。

## Security

- [`SECURITY.md`](SECURITY.md) 記錄安全控制與對應測試、flake 輸入清單、執行期檢查，以及機密、更新與事件處理流程。新增或調整控制、新增輸入或沙箱化程式時，於同一變更同步更新。本儲存庫公開：僅寫控制機制與檢查方式，不寫個人設定細節或可利用弱點。
- 憑證與機密置於私人 `nix-secrets` 儲存庫，透過 sops-nix 注入系統。`inputs.secrets` 會複製進全域可讀的 `/nix/store`，求值時僅能讀取加密檔案或非敏感資料（如 SSH 主機別名）。[`vars/`](vars/) 僅放非機密值。
- 帳號密碼來自 `nix-secrets` 的 `users/hashed-password.yaml`，以 `neededForUsers` 在建立使用者前解密；設定檔絕不放密碼或雜湊。每臺主機均依賴此機制，故為 core 模組。
- 主機以使用者的 `~/.ssh/id_ed25519` 解密（`sops.age.sshKeyPaths`；NixOS 主機直接讀取 `/persistent` 副本），不另置 age 金鑰檔。更換金鑰流程見 [SECURITY.md（Secrets）](SECURITY.md#secrets)。
- 勿將使用者加入 `nix.settings.trusted-users`（受信任使用者可關閉簽章檢查、匯入任意 store 路徑，等同免密碼 root）。僅 `@wheel` 可連線至 daemon（`allowed-users`）。
- root SSH 登入由各主機透過 `services'.openssh.rootLogin` 自行開啟，僅用於遠端部署目標；其餘主機僅接受使用者金鑰再以 `sudo` 提權。root 保留授權金鑰供部署或救援使用。
- `security.sudo.execWheelOnly` 維持關閉：上游 btrbk 模組以專用使用者執行，透過 sudo 規則呼叫 `btrfs`。
- [`core/kernel-hardening.nix`](modules/core/kernel-hardening.nix) 核心基準使用 `lib.mkDefault`，主機以一般定義覆寫，不用 `mkForce`。兩項刻意不收緊：保留 user namespace（Nix 建置沙箱需要）、關閉 `security.protectKernelImage`（會停用休眠）。主機需用 `core'.kernel.blockedModules` 中的模組（如 IPsec VPN）時，直接從該清單移除。
- 沙箱化桌面程式使用 [`lib/nixpak/`](lib/nixpak/) 的 nixpak 模組，並列入 [`tests/security.nix`](tests/security.nix) 的 `sandboxedApps`。僅綁定必要路徑，絕不綁定整個 `$XDG_RUNTIME_DIR`（內含可啟動程式的 niri 控制 socket 與 SSH/GPG agent），也絕不綁定未過濾的 session bus（可透過 systemd user manager 在沙箱外執行指令）。FHS 打包程式可在 nixpak 內執行，內層 FHS 可見範圍受外層沙箱限制。
- 未 follow `nixpkgs` 的輸入各自帶有 nixpkgs，須待上游更新 lock 才取得安全修正；目前無此類輸入。

## Workarounds

所有暫時性權宜做法、版本釘選與已接受的安全例外，均須於引入的同一變更中登記至 [`WORKAROUNDS.md`](WORKAROUNDS.md)：取下一個 `WA-NNN` 編號、寫明移除條件，並在程式碼旁註解引用編號。條件達成後一併刪除程式碼與該列，並於提交訊息註明編號。nixpkgs、核心或 BIOS 更新後，重新檢查相依條目。

## Style and formatting

- 縮排 2 空格、不用 tab、LF 換行、檔尾保留換行、行尾不留空白。
- 編輯 Nix 檔案後僅對本次修改的檔案執行 `nix fmt`，勿順手格式化無關檔案。
- `README.md`、所有 `description`（含 Nix 選項與 `Justfile` 配方說明）、`.gitignore` 註解與提交訊息用英文；`AGENTS.md`、[`SECURITY.md`](SECURITY.md)、[`WORKAROUNDS.md`](WORKAROUNDS.md)、各目錄 README 與 Nix 註解用臺灣繁體中文（設定、檔案、預設、支援）。前三份文件維持英文標題以保留錨點連結。Markdown 內文用全形標點；Nix 註解用半形 `,;:()` 搭配全形 `。、`。
- 註解只說明「為什麼」（限制、上游怪癖、被否決的方案），不重述程式碼，也不在 Nix 檔案開頭前兩行放註解。

## Validation

```bash
nix fmt
just check    # fmt --check、deadnix，以及 nix flake check --no-build --all-systems（包含 eval 測試）
just build    # 建置一臺主機；預設為本機主機名稱，也可以明確指定
```

影響範圍小的變更可只求值受影響選項（`nix eval .#nixosConfigurations.<name>.config.<option>`）；改動主機探索、共用模組或 flake 輸入時，須建置每一臺受影響的主機。

[`tests/`](tests/) 的 eval 測試在每臺主機檢查上述安全規則，並維護對外連接埠、受信任二進位快取與私密持久化路徑清單。刻意更動其中任一項時，於同一變更更新 [`tests/security.nix`](tests/security.nix) 的預期值並說明理由；絕不為了通過檢查而放寬測試（見 [`tests/README.md`](tests/README.md)）。

不應改變系統的重構或純註解變更，須於改動前後記錄 toplevel derivation 並比對：

```bash
nix eval --raw .#nixosConfigurations.<name>.config.system.build.toplevel.drvPath
nix run nixpkgs#nix-diff -- <old.drv> <new.drv>
```

## Deployment

部署一律手動，只在明確要求時執行；絕不把 switch 或遠端部署當成驗證的順帶動作。

```bash
just switch [target]                # 在本機套用主機設定
just deploy <target> root@<host>    # 遠端部署；目標需要 services'.openssh.rootLogin
```

與持久化相關的變更要重開機才生效，重開機之後再相信它們。

## Commit messages

使用 Conventional Commit 標題，scope 以路徑為準：

```text
type(scope): description
```

- 允許的類型：`feat`、`fix`、`refactor`、`chore`、`WIP`（僅用於暫時性進行中快照）。
- 標題用小寫英文，結尾不加句點；內文含專有名詞或完整句子時依一般大小寫。
- 標題含 `type(scope): ` 不超過 50 字元（GitHub 截斷於 72 字元，squash merge 另附 ` (#123)`）。只寫單一變更結果，省略冠詞與贅字，細節放內文。
- 內文於 72 字元換行。
- PR 標題會成為 squash merge 提交標題，遵守相同規則。
- scope 對應變更路徑或元件：單機用 `{host}` 或 `{host}/{service}`，共用模組用領域名（`core`、`hardware`、`services`、`development`、`desktop`、`modules`），flake 層級檔案、[`lib/`](lib/) 與主機探索用 `flake`，文件用 `docs`。
- 描述變更結果，而非列舉編輯過的檔案。

```text
refactor(home): bind flake packages by name instead of their package set   # 72 個字元，太長
refactor(home): bind flake packages directly                               # 44 個字元
```

### Flake lock bumps

更新 [`flake.lock`](flake.lock) 時須摘要上游實質變更，不能只提 lock 檔或修訂雜湊。

1. 執行 `nix flake update <input>`，自輸出或 `git diff -- flake.lock` 記錄新舊修訂。
2. 檢視上游該範圍的變更。GitHub 輸入可用 compare API 或 `gh`：

   ```bash
   curl -s https://api.github.com/repos/<owner>/<repo>/compare/<old>...<new>
   # 或
   gh api repos/<owner>/<repo>/compare/<old>...<new>
   ```

3. 視為供應鏈事件審查。先對照 [SECURITY.md（Flake inputs）](SECURITY.md#flake-inputs) 確認本儲存庫的實際使用範圍：
   - 提供 NixOS / Home Manager 模組的輸入（`home-manager`、`disko`、`preservation`、`sops-nix`）：檢視被匯入模組的差異，留意 `nix.settings` 的 substituter、受信任金鑰或受信任使用者、啟用腳本、root 服務、sudo/polkit 規則、放寬擁有者或權限的 `environment.etc` / `home.file`、`lib.mkForce` 覆寫與 IFD。
   - 套件輸入：確認本儲存庫所用套件的變更與描述相符。
   - `just check` 會攔截新增的快取與對外連接埠；`just build` 會印出與執行中系統的套件差異。
4. 內文僅保留實質變更，安全修正須明確標出。
5. 標題寫出輸入名稱，內文先列修訂範圍再接精簡條列：

   ```text
   chore(flake): update home-manager input

   Update home-manager from f6c09b0b to 70386bb7 (2 commits):
   - summarize the meaningful change
   - summarize another relevant file or commit
   ```

新第三方輸入若有發布版本，釘選至發行標籤或特定提交而非追蹤分支；暫時性釘選須登記於 [`WORKAROUNDS.md`](WORKAROUNDS.md)。

一次更新多個輸入時使用 `chore(flake): update flake inputs` 並逐一列出，或拆成多個提交。勿寫入上游變更紀錄或本機差異無法佐證的細節。
