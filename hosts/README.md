# 主機

每臺機器一個目錄，名稱就是主機名稱。`hosts/default.nix` 會自動探索這些目錄，新增主機不必改 flake。

```text
hosts/
└── <名稱>/    # 一臺 NixOS 主機
```

## 主機目錄放什麼

- `default.nix`：這臺機器開啟的功能、時區與 `stateVersion`。
- 其他 `.nix` 檔：只屬於這臺機器的硬體設定，依主題拆檔，例如磁碟、開機、電源。
- `README.md`：硬體規格與韌體備忘。

第二臺機器也用得到的設定，就做成 `modules/` 底下的模組。

## 新增主機

1. 建立 `hosts/<名稱>/default.nix`。
2. 在 `tests/security.nix` 的 `openPorts` 登記它的對外連接埠，見 `tests/README.md`。
3. 需要遠端部署的主機要開啟 `services'.openssh.rootLogin` 與 `services'.switch-inhibitors.enable`；部署指令為 `just deploy <名稱> root@<位址>`，核心或網路變更時改用 `boot` 模式。
4. 執行 `just build <名稱>` 確認能建置。
