host := env("HOST", `hostname -s`)

# 列出所有可用的配方。
default:
    @just --list

# 格式化所有 Nix 檔案。
fmt:
    @nix fmt .

# 檢查格式、死碼與文字檔,求值所有主機並執行 tests/ 的 eval 測試。
check:
    @nix fmt . -- --check
    @deadnix --fail .
    @scripts/check-text.sh
    @nix flake check --no-build --all-systems

# 安裝 commit-msg 檢查。
hooks:
    @git config core.hooksPath .githooks

# 建置主機設定,不啟用;顯示與目前系統的差異,結果連結至 ./result。
build target=host:
    @nh os build path:. -H {{target}} --out-link result

# 建置並啟用主機設定。
switch target=host:
    @nh os switch path:. -H {{target}}

# 部署遠端 NixOS 主機,於本機建置;以 root 連入,目標須開啟 services'.openssh.rootLogin。
# 目標開啟 switch 保護時,核心或網路變更要用 boot 模式,重開機後再連。
deploy target remote mode="switch":
    @nixos-rebuild {{mode}} --flake .#{{target}} --target-host {{remote}}

# 更新所有 flake 輸入。
update:
    @nix flake update

# 更新單一 flake 輸入。
update-input input:
    @nix flake update {{input}}

# 清理舊的 generations 與不再被引用的 store 路徑。
gc:
    @nh clean all --keep 8 --keep-since 14d --ask
