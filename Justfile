host := env("HOST", `hostname -s`)

# 列出可用配方
[private]
default:
    @just --list --unsorted --list-heading '{{ "可用配方：\n" }}'

# 格式化 Nix 檔案
[group('檢查與格式化')]
fmt:
    @nix fmt .

# 格式、lint 與 eval 測試
[group('檢查與格式化')]
check:
    @nix fmt . -- --check
    @deadnix --fail .
    @statix check .
    @nix flake check --no-build --all-systems

# 建置至 ./result 並顯示套件差異
[group('建置與部署')]
build target=host:
    @nh os build path:. -H {{target}} --out-link result

# 建置並套用本機設定
[group('建置與部署')]
switch target=host:
    @nh os switch path:. -H {{target}}

# 遠端部署（須開啟 rootLogin）
[group('建置與部署')]
deploy target remote:
    @nh os switch path:. -H {{target}} --target-host {{remote}}

# 以 nixos-rebuild 建置
[group('原生指令備援')]
build-native target=host:
    @nixos-rebuild build --flake path:.#{{target}}

# 以 nixos-rebuild 套用本機設定
[group('原生指令備援')]
switch-native target=host:
    @sudo nixos-rebuild switch --flake path:.#{{target}}

# 以 nixos-rebuild 遠端部署（須開啟 rootLogin）
[group('原生指令備援')]
deploy-native target remote:
    @nixos-rebuild switch --flake path:.#{{target}} --target-host {{remote}}

# 更新全部 flake 輸入
[group('維護與更新')]
update:
    @nix flake update

# 更新單一 flake 輸入
[group('維護與更新')]
update-input input:
    @nix flake update {{input}}

# 清理舊世代與 store
[group('維護與更新')]
gc keep="5" since="14d":
    @nh clean all --keep {{keep}} --keep-since {{since}} --keep-one --ask
