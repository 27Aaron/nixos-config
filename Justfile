host := env("HOST", `hostname -s`)

# 列出可用配方
[private]
default:
    @just --list --unsorted --list-heading '{{ "可用配方：\n" }}'

# 格式化 Nix 文件
[group('检查与格式化')]
fmt:
    @nix fmt .

# 格式、lint 与求值测试
[group('检查与格式化')]
check:
    @nix fmt . -- --check
    @deadnix --fail .
    @statix check .
    @nix flake check --no-build --all-systems

# 构建到 ./result 并显示软件包差异
[group('构建与部署')]
build target=host:
    @nh os build path:. -H {{target}} --out-link result

# 构建并应用本机配置
[group('构建与部署')]
switch target=host:
    @nh os switch path:. -H {{target}}

# 远程部署（须开启 rootLogin）
[group('构建与部署')]
deploy target remote:
    @nh os switch path:. -H {{target}} --target-host {{remote}}

# 使用 nixos-rebuild 构建
[group('原生命令回退')]
build-native target=host:
    @nixos-rebuild build --flake path:.#{{target}}

# 使用 nixos-rebuild 应用本机配置
[group('原生命令回退')]
switch-native target=host:
    @sudo nixos-rebuild switch --flake path:.#{{target}}

# 使用 nixos-rebuild 远程部署（须开启 rootLogin）
[group('原生命令回退')]
deploy-native target remote:
    @nixos-rebuild switch --flake path:.#{{target}} --target-host {{remote}}

# 更新全部 flake 输入
[group('维护与更新')]
update:
    @nix flake update

# 更新单个 flake 输入
[group('维护与更新')]
update-input input:
    @nix flake update {{input}}

# 清理旧代与 store
[group('维护与更新')]
gc keep="5" since="14d":
    @nh clean all --keep {{keep}} --keep-since {{since}} --keep-one --ask
