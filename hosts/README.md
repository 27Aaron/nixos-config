# 主機

每臺機器一個目錄，目錄名稱就是主機名稱。`hosts/default.nix` 會自動探索這些目錄，新增主機不必改 flake。

```text
hosts/
└── <名稱>/    # 一臺 NixOS 主機
```

## 主機目錄放什麼

- `default.nix`：這臺機器開了哪些功能，以及時區與 `stateVersion`。
- 其他 `.nix` 檔：只屬於這臺機器的硬體設定，依主題拆檔，例如磁碟、開機、電源。
- `README.md`：硬體規格與韌體備忘。

第二臺機器也用得到的設定，就做成 `modules/` 底下的模組。

## 新增主機

1. 建立 `hosts/<名稱>/default.nix` 與 `hosts/<名稱>/README.md`，並更新根目錄 `README.md` 的主機表。
2. 將該主機的 SSH 金鑰加入私人 `nix-secrets` 的 `.sops.yaml` 並執行 `sops updatekeys`（每臺主機都需要解密帳號密碼）。
3. 在 `tests/security.nix` 的 `openPorts` 登記它的對外連接埠，見 `tests/README.md`。
4. 要遠端部署的主機，開啟 `services'.openssh.rootLogin`（或 `profiles'.server`），之後以 `just deploy <名稱> root@<位址>` 部署。
5. 執行 `just check` 與 `just build <名稱>` 確認能通過測試並建置。
