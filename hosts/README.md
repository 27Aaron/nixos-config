# 主机

每台机器一个目录，目录名即主机名；`hosts/default.nix` 自动发现，新增主机无需改 flake。

```text
hosts/
└── {host}/    # 一台 NixOS 主机
```

## 主机目录结构

- `default.nix`：主机功能开关、时区与 `stateVersion`。
- 其他 `.nix` 文件：单机硬件与网络配置，按主题拆文件（如 `network.nix`）。
- `README.md`：硬件规格与固件备忘。

多机共享配置放 `modules/`。

## 新增主机

1. 创建 `hosts/{host}/default.nix` 与 `hosts/{host}/README.md`，更新根目录 `README.md` 的主机表。
2. 在私有 `nix-secrets` 的 `.sops.yaml` 加入该主机 SSH 密钥，运行 `sops updatekeys`。
3. 在 `tests/security.nix` 的 `openPorts` 登记对外端口（见 `tests/README.md`）。
4. 需要远程部署时开启 `services'.openssh.rootLogin`（或 `profiles'.server`），再运行 `just deploy {host} root@{addr}`。
5. 运行 `just check` 与 `just build {host}`，确认测试与构建通过。
