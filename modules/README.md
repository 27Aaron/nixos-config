# 模块

所有可复用配置按用途分目录存放；主机只负责开关，实现都在模块里。

```text
modules/
├── core/            # 每台主机固定生效的精简核心
│   ├── cli/         # 日常命令行工具：git、ssh、监控与基础工具
│   └── shell/       # fish、提示符、历史与目录跳转（eza、zoxide）
├── hardware/        # 引导（boot/）、磁盘（disko）、蓝牙、内存（zram、ramdisk）、KVM 客户机与持久化
├── services/        # 后台与网络服务（SSH、NetworkManager、fail2ban、fwupd、DNS、mDNS、mihomo、magpie、samba、vnstat、power/）
├── development/     # 开发工具与 AI agent（antigravity-cli、claude-code、cli、direnv、helix、lazygit、rust、tmux、wakatime-cli）
├── desktop/         # 桌面专用模块（顶层放 dconf、fcitx5、gnome-keyring、pipewire 等子系统）
│   ├── session/     # 登录管理器、窗口管理器、桌面外壳（niri、noctalia、noctalia-greeter、plasma、plasma-login-manager）
│   ├── appearance/  # 字体、主题、光标（fonts、theme、cursor）
│   ├── files/       # 文件管理器、回收站、用户目录、默认程序（luciole、trash、user-dirs、mime-apps）
│   ├── apps/        # 独立桌面应用（1password、kitty、magpie、media、seahorse、telegram）
│   ├── browsers/    # 浏览器（chrome、firefox）
│   └── editors/     # 编辑器（vscode、zed）
└── profiles/        # 可组合的主机角色预设（server）
```

每个目录由 `hosts/default.nix` 通过 `lib/default.nix` 的 `listModules` 自动收集，无需手动导入；含 `default.nix` 的子目录只加载该文件。

## 分类原则

从通用到专用，取第一个匹配的位置：

1. 全主机必需且不可关闭 → `core/`
2. 硬件、引导、磁盘、内存或持久化 → `hardware/`
3. 后台或网络服务（SSH、代理、DNS、监控等）→ `services/`
4. 开发工具 → `development/`
5. 仅桌面环境适用（登录器、窗口管理器、桌面外壳、文件管理器等）→ `desktop/`
6. 跨主机共享的角色组合（仅用 `lib.mkDefault` 启用上述模块）→ `profiles/`

选项命名空间取自目录名，加单引号与上游区分（如 `hardware'.*`、`development'.*`、`profiles'.*`）；子目录仅用于分组，不增加命名空间层级。

## 用户层配置

所有模块均为 NixOS 模块。同一程序的系统配置、Home Manager 配置与持久化写在同文件；Home Manager 写入 `hm'`（`home-manager.users.<用户>` 别名），账号配置写入 `user'`（`users.users.<用户>` 别名）：

```nix
config = lib.mkIf cfg.enable {
  hm'.programs.example.enable = true;

  preservation'.user.directories = [
    ".config/example"
  ];
};
```

## 开关

`core/` 模块固定启用、不设开关，只放全主机必需项；其余模块默认关闭，由主机在 `default.nix` 中按需开启。

## 持久化

根目录为 tmpfs，仅登记路径会保留。系统与用户状态分别登记在 `preservation'.os` 与 `preservation'.user`，由 `hardware/persistence.nix` 在 `hardware'.persistence.enable` 为真时统一转发，各模块无需重复判断。目录默认赋予 `mode = "0700"`、文件默认 `mode = "0600"`；仅在需要共享权限时显式声明 `mode`。状态在对应程序的模块内登记，`hardware/persistence.nix` 只负责 NixOS 与 systemd 自身状态（`/var/lib/nixos`、`/var/log`、`machine-id` 等）。`~/.cache` 不整体保留，只登记必需缓存。
