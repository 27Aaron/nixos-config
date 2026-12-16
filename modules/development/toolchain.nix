{
  config,
  lib,
  pkgs,
  vars,
  ...
}:
let
  cfg = config.development'.toolchain;
  sessionPath = config.home-manager.users.${vars.username}.home.sessionPath;
in
{
  options.development'.toolchain.enable = lib.mkEnableOption "language toolchains and language servers";

  config = lib.mkIf cfg.enable {
    # 全域基底工具鏈,專案特定版本由 direnv 或 uv 管理。
    hm'.home.packages = [
      pkgs.nixd
      # nixfmt-rs 提供 nixfmt(供 Zed 格式化使用)。
      pkgs.nixfmt-rs
      pkgs.deadnix

      # Python 專案版本由 uv 或 direnv 管理。
      pkgs.python3
      pkgs.basedpyright
      pkgs.ruff

      pkgs.go
      pkgs.gopls

      pkgs.rustc
      pkgs.cargo
      pkgs.rustfmt
      pkgs.clippy
      pkgs.rust-analyzer

      pkgs.nodejs
      pkgs.pnpm
      pkgs.typescript
      pkgs.vtsls

      # 供編輯器檢查 package.json 套件版本,避免自行下載。
      pkgs.package-version-server
    ];

    # 避開家目錄頂層 ~/go,集中至 XDG 資料目錄。
    hm'.home.sessionVariables.GOPATH = "$HOME/.local/share/go";
    # systemd --user 與圖形會話不載入 shell profile,同步寫入 environment.d。
    hm'.systemd.user.sessionVariables.GOPATH = "$HOME/.local/share/go";

    # NixOS 與 Home Manager 預設不將這些目錄加入 PATH,go install 與 uv tool install 的產物會找不到。
    hm'.home.sessionPath = [
      "$HOME/.local/bin"
      "$HOME/.local/share/go/bin"
    ];

    # environment.d 依檔名排序,較晚的 90-... 才能覆寫 NixOS 的 50-systemd-path.conf。
    hm'.xdg.configFile = lib.optionalAttrs (sessionPath != [ ]) {
      "environment.d/90-session-path.conf".text = ''
        PATH="${lib.concatStringsSep ":" sessionPath}:''${PATH}"
      '';
    };

    # 保留建置與套件快取、uv tool 的執行檔連結及 go env -w 設定;
    # ~/.cargo 可能含 credentials.toml,須設 0700。
    preservation'.user.directories = [
      ".cache/go-build"
      ".local/share/go"
      # uv tool install 的執行檔連結位於 .local/bin。
      ".local/bin"
      ".config/go"
      {
        directory = ".cargo";
        mode = "0700";
      }
      ".cache/pnpm"
      ".local/share/pnpm"
      ".local/state/pnpm"
    ];
  };
}
