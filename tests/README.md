# 測試

`just check` 執行這裡的 eval 測試：求值每臺主機的設定並與預期值比對，不建置也不啟用系統。測試位於 `checks.x86_64-linux`。

單獨執行：

```bash
nix build --no-link .#checks.x86_64-linux.eval-tests
nix eval --raw .#checks.x86_64-linux.eval-tests.text
```

## 案例怎麼寫

每個案例是一個函式，接收一臺主機的 `nixosSystem` 結果，回傳 `expr`（實際值）與 `expected`（預期值）：

```nix
nix-trust =
  { config, ... }:
  {
    expr = config.nix.settings.trusted-users;
    expected = [ "root" ];
  };
```

- 主機案例都在 `security.nix`，每個案例套用到每臺主機，新增主機時自動涵蓋。
- 全儲存庫的案例在 `repo.nix`，只執行一次，檢查 Workarounds 表格、flake 輸入、nixpak 綁定規則，以及 README 主機表與 core 模組的 enable 選項。
- `nixpak.nix` 只執行一次，求值 `lib/nixpak/` 的沙箱設定，檢查每個 app 的負向允許面（不綁整個裝置樹、`/sys`、system bus、家目錄或 runtime dir）與必要能力。新增沙箱程式時要同時加案例。
- 只對部分主機有意義的設定，用 `lib.optionalAttrs` 讓實際值與預期值同時變成空集合。
- 預期值要寫成具體的值，或只依主機宣告的意圖推導（例如 `services'.openssh.rootLogin`）。不要照抄被測模組的實作，否則模組寫錯時測試也會跟著錯。
- 失敗訊息會列出主機、案例名稱、預期值與實際值。

## 清單

`security.nix` 開頭的清單記錄安全決定；改動清單等於做了一次決定，要在同一個變更裡說明理由：

- `openPorts`：各主機對外開放的連接埠、只對特定介面開放的連接埠，以及 `networking.firewall.extraInputRules` 的每一行。服務新開了連接埠或加了規則，或新增主機，都要在這裡登記。
- `caches`：信任的二進位快取與簽章金鑰。每一個都能把任意 store 路徑送進系統。
- `privateDirs`、`privateFiles`、`privateSystemDirs`：持久化後必須只有擁有者能讀的路徑。
- `kernelSysctl`、`blockedModules`：每臺主機的核心參數基準與禁止載入的模組。
- `sandboxedApps`：只能以 nixpak 沙箱版本安裝的程式。
- `remoteHosts`：以 root 遠端部署、必須開啟 switch 保護的主機；核心、initrd、systemd 或網路變更要用 `boot` 模式部署。
- `smallDiskHosts`：20 GB 磁碟的 VM，store 的緊急回收門檻較低。
- `rootInputs`（`repo.nix`）：允許的 flake 輸入；新增輸入要在同一個變更裡登記並說明理由，且每個輸入的 nixpkgs 都必須 follow 根 nixpkgs。
