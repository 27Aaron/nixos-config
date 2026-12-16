# 模組

所有可重用設定集中於此，依用途分目錄；主機只負責開關，實作都在模組裡。

```text
modules/
├── core/            # 每臺主機一律生效的精簡核心
│   ├── cli/         # 日常命令列工具：git、ssh、監控與基礎套件
│   └── shell/       # fish、zsh、提示列、歷史與導覽工具（eza、zoxide）
├── hardware/        # 硬體、開機（boot/）、磁碟、KVM 客體機與持久化
├── services/        # 背景服務，伺服器也可能用到
│   ├── monitoring/  # 主機與流量指標
│   ├── network/     # SSH、代理、DNS、mDNS、網路管理
│   ├── power/       # 電源管理與省電設定檔服務（upower、power-profiles-daemon）
│   └── storage/     # 快照、scrub、磁碟健康、zram
├── development/     # 開發環境、工作站 CLI、工具鏈與 AI agent（agents/）
├── desktop/         # 桌面專用模組（頂層放 dconf、fcitx5、gnome-keyring、pipewire 等子系統）
│   ├── session/     # 登入畫面、視窗管理器、桌面外殼
│   ├── appearance/  # 字型、主題、游標
│   ├── files/       # 檔案總管、回收桶、使用者目錄、預設程式
│   ├── apps/        # 獨立桌面應用程式（1Password、kitty、magpie、seahorse、Telegram）
│   └── browsers/、editors/、gaming/
└── profiles/        # 可組合的主機角色預設（基礎角色 desktop/server；疊加層 development/gaming）
```

每個目錄都由 `hosts/default.nix` 透過 `lib/default.nix` 的 `listModules` 自動收集，不必手動匯入；子目錄若含 `default.nix`，只載入該檔。

## 分類原則

由通用到專用，選第一個符合的位置：

1. 全主機必備且不可關閉 → `core/`
2. 硬體、開機、磁碟或持久化 → `hardware/`
3. 伺服器亦可能使用的服務（SSH、快照、代理等）→ `services/`
4. 開發工具（伺服器亦可能使用）→ `development/`
5. 僅桌面環境適用（登入畫面、視窗管理器、輸入法、瀏覽器等）→ `desktop/`
6. 跨主機共用的角色組合（僅以 `lib.mkDefault` 啟用上述模組）→ `profiles/`

選項命名空間取自目錄名，加上單引號與上游區隔（如 `hardware'.*`、`development'.*`、`profiles'.*`）；子目錄僅作分組，不增加命名空間層級。

## 使用者層設定

所有模組均為 NixOS 模組。程式的系統設定、Home Manager 設定與持久化集中於同檔；Home Manager 寫在 `hm'`（`home-manager.users.<使用者>` 別名），帳號設定寫在 `user'`（`users.users.<使用者>` 別名）：

```nix
config = lib.mkIf cfg.enable {
  hm'.programs.kitty.enable = true;

  preservation'.user.directories = [
    ".config/kitty"
  ];
};
```

## 開關

`core/` 模組固定啟用、不設開關，僅放全主機必備項目；其餘模組預設關閉，由主機在 `default.nix` 開啟，避免伺服器引入不需要的功能。

## 持久化

根目錄為 tmpfs，僅已登記路徑會保留。系統與使用者狀態分別登記於 `preservation'.os` 與 `preservation'.user`，由 `hardware/persistence.nix` 在 `hardware'.persistence.enable` 為真時統一轉送，各模組不必重複判斷。狀態登記在對應程式的模組內；`hardware/persistence.nix` 僅負責 NixOS 與 systemd 自身狀態（`/var/lib/nixos`、`/var/log`、machine-id 等）。`~/.cache` 不整體保留，僅登記必要快取。含金鑰、憑證、工作階段或歷史紀錄的目錄須加 `mode = "0700"`。
