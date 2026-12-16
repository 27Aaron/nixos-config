# 測試

`just check` 執行這裡的 eval 測試：求值每臺主機設定並與預期值比對，不建置、不啟用系統。測試位於 `checks.x86_64-linux`。

單獨執行：

```bash
nix build --no-link .#checks.x86_64-linux.eval-tests
nix eval --raw .#checks.x86_64-linux.eval-tests.text
```

## 案例結構

每個案例為一個函式，接收主機的 `nixosSystem` 結果，回傳 `expr`（實際值）與 `expected`（預期值）：

```nix
nix-trust =
  { config, ... }:
  {
    expr = config.nix.settings.trusted-users;
    expected = [ "root" ];
  };
```

- 案例集中於 `security.nix`，自動涵蓋所有主機（含新增主機）。
- 案例與清單項目依名稱排序；`privateDirs` 先依用途分組，組內依名稱排序。
- 僅適用部分主機的設定，以 `lib.optionalAttrs` 讓實際值與預期值同為空集合。
- 預期值寫成具體值，或只依主機宣告的意圖推導（如 `services'.openssh.rootLogin`）；勿照抄被測模組實作，以免模組錯誤被測試掩蓋。
- 失敗時輸出主機、案例名稱、預期值與實際值。

## 清單

`security.nix` 開頭的清單即安全基線。修改清單等同變更安全決定，須於同一變更說明理由：

- `openPorts`：各主機對外開放、僅限特定介面開放的連接埠，`networking.firewall.extraInputRules` / `extraForwardRules` 的每一行，以及自訂 `networking.nftables.tables`。服務新增連接埠、規則或 table、新增主機，都須在此登記。
- `baseCaches`、`numtideCache`：信任的二進位快取與簽章金鑰。任一項都能把任意 store 路徑送進系統。
- `privateDirs`、`privateFiles`、`privateSystemDirs`、`privateSystemFiles`：一旦持久化，就必須只有擁有者能讀的路徑。
- `kernelSysctl`、`blockedModules`：每臺主機的核心參數基準與禁止載入的模組。
- `sandboxedApps`：只能以 nixpak 沙箱版本安裝的程式。
