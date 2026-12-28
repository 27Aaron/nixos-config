# Agent Instructions

本仓库以 Nix flake 管理 Proxmox VE 虚拟机与物理机上的 NixOS 配置。根目录为 tmpfs，每次开机清空，仅登记到 [preservation](https://github.com/nix-community/preservation) 的状态保留在 Btrfs 子卷上。所有配置保持声明式与可组合，部署前须通过求值检查。

## Repository layout

| 路径 | 内容 |
|---|---|
| [`flake.nix`](flake.nix) | flake 输入与输出 |
| [`lib/`](lib/) | 模块收集器与共享服务辅助函数 |
| [`hosts/`](hosts/) | 各主机目录（自动发现） |
| [`modules/`](modules/) | 按用途分类的可复用模块 |
| [`modules/core/`](modules/core/) | 全主机固定启用的基础模块（含 shell、Git 等日常 CLI） |
| [`modules/hardware/`](modules/hardware/)、[`modules/services/`](modules/services/) | 硬件与系统服务模块（默认关闭） |
| [`modules/development/`](modules/development/) | 开发工具与 AI agent（默认关闭） |
| [`modules/desktop/`](modules/desktop/) | 桌面专用模块（默认关闭） |
| [`modules/profiles/`](modules/profiles/) | 用 `lib.mkDefault` 组合的主机角色预设（默认关闭） |
| [`tests/`](tests/) | `just check` 执行的求值测试 |
| [`vars/`](vars/) | 共享非机密值 |
| [`SECURITY.md`](SECURITY.md) | 安全控制与对应测试、flake 输入、机密与更新流程 |
| [`WORKAROUNDS.md`](WORKAROUNDS.md) | 临时方案、版本固定与安全例外 |

`hosts/`、各主机目录、`modules/` 与 `tests/` 均附 `README.md` 说明放置规则；新增文件前先阅读，变更导致过时时同步更新。

## Host discovery

每个 `hosts/<name>/default.nix` 自动对应 `nixosConfigurations.<name>`，并以 `hostName` 传入目录名。`default.nix` 只放功能开关、时区与 `stateVersion`；单机硬件与网络配置按主题拆到同目录其他文件，多机共享配置移至 [`modules/`](modules/)。

## Module conventions

- 模块由 [`lib/default.nix`](lib/default.nix) 的 `listModules` 自动收集；含 `default.nix` 的子目录只加载该文件。共享辅助函数（如 `systemdHardening`、`mkWaitForAddress`）通过 `specialArgs` 以 `lib'` 注入，模块不以相对路径直接 `import` `lib/`。
- 模块放在可工作的最通用层级，顺序见 [`modules/README.md`](modules/README.md)。
- 所有模块均为 NixOS 模块。用户配置通过 `hm'`（`home-manager.users.<用户>` 别名）与 `user'`（`users.users.<用户>` 别名）写在同文件，与系统配置和持久化集中管理，不另拆 Home Manager 模块。
- `core/` 下的模块固定生效，不设 `enable` 选项；其余模块默认关闭，命名空间与 `enable` 开关与相邻模块保持一致。
- 单文件只负责一个程序或主题；体量增大时改为以 `default.nix` 为入口的子目录。

## Persistence

- 未登记路径重启即丢失。状态在产生它的模块内登记：系统状态写入 `preservation'.os`，家目录状态写入 `preservation'.user`，由 [`modules/hardware/persistence.nix`](modules/hardware/persistence.nix) 在 `hardware'.persistence.enable` 为真时统一转发，各模块无需包裹 `lib.mkIf config.hardware'.persistence.enable`。
- `preservation'` 默认为目录应用 `mode = "0700"`、为文件应用 `mode = "0600"`；仅在明确需要共享权限（如 `0755`、`0644`）时显式声明 `mode`，并同步登记到 `tests/security.nix`。
- `~/.cache` 不整体持久化，仅列出必须保留的缓存。
- 服务可能由上游模块启用时，按最终状态决定是否持久化，而非仅看本模块开关。
- 先写临时文件再 `rename()` 覆盖的程序（如 logrotate）在单文件 bind mount 上会报 `EBUSY`，改为持久化上层目录。
- `machine-id` 采用 bind mount 并抑制 `systemd-machine-id-commit.service`，不要混用 symlink 方案的 commit 覆盖。

## Security

- [`SECURITY.md`](SECURITY.md) 记录安全控制与测试、flake 输入、运行时检查，以及机密、更新与事件响应流程；调整安全控制或增删输入时在同一变更中更新。本仓库公开，只写控制机制与验证方法，不泄露个人配置细节或可利用弱点。
- 凭据与机密存于私有 `nix-secrets` 仓库，通过 sops-nix 注入。`inputs.secrets` 会复制到全局可读的 `/nix/store`，求值时只能读取加密文件或非敏感数据。[`vars/`](vars/) 仅放非机密值。
- 账号密码来自 `nix-secrets` 的 `users/hashed-password.yaml`，以 `neededForUsers` 在创建用户前解密；配置中绝不出现密码或哈希。每台主机都依赖此机制，因此放在 `core/`。
- 主机用用户的 `~/.ssh/id_ed25519` 解密（`sops.age.sshKeyPaths`；持久化主机直接读取 `/persistent` 副本），不另放 age 密钥文件。轮换密钥见 [SECURITY.md（Secrets）](SECURITY.md#secrets)。
- 禁止将普通用户加入 `nix.settings.trusted-users`（受信任用户可关闭签名校验、导入任意 store 路径，等同免密 root）。仅 `@wheel` 可连接 daemon（`allowed-users`）。
- root SSH 登录由各主机通过 `services'.openssh.rootLogin` 单独开启，仅用于远程部署目标；其余主机只允许普通用户密钥登录后 `sudo` 提权。root 保留授权公钥供部署或救援使用。
- [`core/kernel.nix`](modules/core/kernel.nix) 内核基线使用 `lib.mkDefault`，主机用普通定义覆盖，不用 `mkForce`。两项刻意不收紧：保留 user namespace（Nix 构建沙箱需要）、关闭 `security.protectKernelImage`（兼容上游）。主机需要 `core'.kernel.blockedModules` 中的模块（如 IPsec VPN）时，直接从列表中移除。
- 未 follow `nixpkgs` 的输入各自携带 nixpkgs，必须等上游更新 lock 才能获得安全修复；当前无此类输入。

## Workarounds

所有临时方案、版本固定与已接受的安全例外，必须在引入的同一变更中登记到 [`WORKAROUNDS.md`](WORKAROUNDS.md)：取下一个 `WA-NNN` 编号、写明移除条件，并在代码旁注释引用编号。条件满足后同步删除代码与对应条目，并在提交信息中注明编号。nixpkgs 或内核更新后复查相关条目。

## Style and formatting

- 缩进 2 空格，不用 tab，LF 换行，文件末尾保留换行，行尾不留空白。
- 编辑 Nix 文件后仅对本次修改的文件执行 `nix fmt`，不要格式化无关文件。
- Nix 选项 `description`、断言消息、systemd 单元描述、`.gitignore` 注释与提交信息用英文；Markdown 文档、`Justfile` 配方说明与 Nix 注释用简体中文（配置、文件、默认、支持）。`AGENTS.md`、[`SECURITY.md`](SECURITY.md)、[`WORKAROUNDS.md`](WORKAROUNDS.md) 保持英文标题以保留锚点链接。Markdown 与 Nix 注释统一使用中文全角标点。
- 注释只说明“为什么”（上游限制、边界条件、被否决方案），不复述代码，也不在 Nix 文件前两行放注释。

## Validation

```bash
nix fmt
just check    # fmt --check、deadnix、statix 与 nix flake check --no-build --all-systems（含求值测试）
just build    # 构建一台主机；默认取本机主机名，也可显式指定
```

影响范围小的改动可只求值受影响选项（`nix eval .#nixosConfigurations.<name>.config.<option>`）；改动主机发现、共享模块或 flake 输入时，必须构建每一台受影响的主机。

[`tests/`](tests/) 的求值测试在每台主机校验上述安全规则，并维护对外端口、受信任二进制缓存与持久化权限白名单。刻意改动其中任一项时，在同一变更中更新 [`tests/security.nix`](tests/security.nix) 的预期值并说明理由；绝不为通过检查而放宽测试（见 [`tests/README.md`](tests/README.md)）。

不应改变系统行为的重构或纯注释改动，须在改动前后记录 toplevel derivation 并比对：

```bash
nix eval --raw .#nixosConfigurations.<name>.config.system.build.toplevel.drvPath
nix run nixpkgs#nix-diff -- <old.drv> <new.drv>
```

## Deployment

部署一律手动，仅在明确要求时执行；绝不把 switch 或远程部署当成验证的顺带动作。

```bash
just switch [target]                # 在本机应用主机配置
just deploy <target> root@<host>    # 远程部署；目标须开启 services'.openssh.rootLogin
```

持久化相关变更重启后才生效，验证以重启后为准。

## Commit messages

使用 Conventional Commit 标题，scope 以路径为准：

```text
type(scope): description
```

- 允许类型：`feat`、`fix`、`refactor`、`chore`、`WIP`（仅用于临时快照）。
- 标题用小写英文，结尾不加句点；正文含专有名词或完整句子时按常规大小写。
- 标题含 `type(scope): ` 不超过 50 字符（GitHub 截断于 72 字符，squash merge 会附 ` (#123)`）。只概括单一结果，省去冠词与冗余词，细节放正文。
- 正文在 72 字符换行。
- PR 标题会成为 squash merge 提交标题，遵守相同规则。
- scope 对应变更路径或组件：单机用 `{host}` 或 `{host}/{service}`，共享模块用领域名（`core`、`hardware`、`services`、`development`、`modules`），flake 级文件、[`lib/`](lib/) 与主机发现用 `flake`，文档用 `docs`。
- 描述变更结果，不列举改过的文件名。

```text
refactor(home): bind flake packages by name instead of their package set   # 72 字符，过长
refactor(home): bind flake packages directly                               # 44 字符
```

### Flake lock bumps

更新 [`flake.lock`](flake.lock) 时必须总结上游实质变更，不能只提 lock 文件或提交哈希。

1. 运行 `nix flake update <input>`，从输出或 `git diff -- flake.lock` 记录新旧提交。
2. 查看上游该范围的变更。GitHub 输入可用 compare API 或 `gh`：

   ```bash
   curl -s https://api.github.com/repos/<owner>/<repo>/compare/<old>...<new>
   # 或
   gh api repos/<owner>/<repo>/compare/<old>...<new>
   ```

3. 按供应链事件审查。先对照 [SECURITY.md（Flake inputs）](SECURITY.md#flake-inputs) 确认本仓库的实际使用范围：
   - 提供 NixOS / Home Manager 模块的输入（`home-manager`、`disko`、`preservation`、`lanzaboote`、`sops-nix`）：检查被导入模块的变更，重点关注 `nix.settings` 的 substituter、受信任密钥或受信任用户、激活脚本、root 服务、sudo/polkit 规则、放宽属主或权限的 `environment.etc` / `home.file`、`lib.mkForce` 覆盖以及 IFD。
   - 软件包输入：确认所用软件包的改动与上游描述一致。
   - `just check` 会拦截新增的缓存与对外端口；`just build` 会打印与当前系统的软件包差异。
4. 正文只保留实质变更，安全修复须明确标出。
5. 标题写明输入名，正文先列提交范围再接精简列表：

   ```text
   chore(flake): update home-manager input

   Update home-manager from f6c09b0b to 70386bb7 (2 commits):
   - summarize the meaningful change
   - summarize another relevant file or commit
   ```

新第三方输入如有发布版本，固定到发行标签或具体提交而非跟踪分支；临时固定须登记到 [`WORKAROUNDS.md`](WORKAROUNDS.md)。

一次更新多个输入时使用 `chore(flake): update flake inputs` 并逐项列出，或拆成多个提交。不要写入上游变更记录或本地差异无法佐证的细节。
