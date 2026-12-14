# 測試

`just check` 會執行這裡的 eval 測試：求值每臺主機的設定，與預期值比對，不建置、也不啟用系統。測試在 `checks.x86_64-linux`。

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
- 僅適用於部分主機的設定，用 `lib.optionalAttrs` 使實際值與預期值同為空集合。
- 預期值寫為具體值，或僅依主機宣告的意圖推導（如 `services'.openssh.rootLogin`）；勿照抄被測模組實作，避免模組錯誤被測試掩蓋。
- 失敗時輸出主機、案例名稱、預期值與實際值。

## 清單

`security.nix` 開頭的清單即安全基線。修改清單等同變更安全決定，須於同一變更說明理由：

- `openPorts`：各主機對外開放的連接埠、只對特定介面開放的連接埠，以及 `networking.firewall.extraInputRules` 的每一行。服務新開了連接埠或加了規則，或新增主機，都要在這裡登記。
- `caches`：信任的二進位快取與簽章金鑰。每一個都能把任意 store 路徑送進系統。
- `privateDirs`、`privateFiles`、`privateSystemDirs`：一旦持久化，就必須只有擁有者能讀的路徑。
- `kernelSysctl`、`blockedModules`：每臺主機的核心參數基準與禁止載入的模組。
- `sandboxedApps`：只能以 nixpak 沙箱版本安裝的程式。
