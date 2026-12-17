# 主機

每臺機器一個目錄，名稱即主機名稱；`hosts/default.nix` 自動探索，新增主機不必改 flake。

```text
hosts/
└── {host}/    # 一臺 NixOS 主機
```

## 主機目錄結構

- `default.nix`：主機功能開關、時區與 `stateVersion`。
- 其他 `.nix` 檔：單機硬體與網路設定，依主題拆檔（如 `network.nix`）。
- `README.md`：硬體規格與韌體備忘。

多機共用設定放 `modules/`。

## 新增主機

1. 建立 `hosts/{host}/default.nix` 與 `hosts/{host}/README.md`，更新根目錄 `README.md` 的主機表。
2. 在私人 `nix-secrets` 的 `.sops.yaml` 加入該主機 SSH 金鑰，執行 `sops updatekeys`。
3. 在 `tests/security.nix` 的 `openPorts` 登記對外連接埠（見 `tests/README.md`）。
4. 需遠端部署時開啟 `services'.openssh.rootLogin`（或 `profiles'.server`），再執行 `just deploy {host} root@{addr}`。
5. 執行 `just check` 與 `just build {host}`，確認測試與建置通過。
