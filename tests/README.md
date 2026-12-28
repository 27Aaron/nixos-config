# 测试

`just check` 执行这里的求值测试：求值每台主机配置并与预期值比对，不构建、不激活系统。测试挂在 `checks.<system>` 下（`x86_64-linux` 与 `aarch64-linux`）。

单独执行：

```bash
nix build --no-link .#checks.x86_64-linux.eval-tests
nix eval --raw .#checks.x86_64-linux.eval-tests.text
nix eval --raw .#checks.aarch64-linux.eval-tests.text
```

## 用例结构

每个用例是一个函数，接收主机的 `nixosSystem` 结果，返回 `expr`（实际值）与 `expected`（预期值）：

```nix
nix-trust =
  { config, ... }:
  {
    expr = config.nix.settings.trusted-users;
    expected = [ "root" ];
  };
```

- 用例集中在 `security.nix`，自动覆盖全部主机（含新增主机）。
- 用例与白名单条目按名称排序。
- 仅适用部分主机的配置，用 `lib.optionalAttrs` 让实际值与预期值同为空集合。
- 预期值写死具体值，或仅根据主机声明的意图推导（如 `services'.openssh.rootLogin`）；不要照抄被测模块实现，以免掩盖模块缺陷。
- 失败时输出主机名、用例名、预期值与实际值。

## 基线清单

`security.nix` 顶部的清单即安全基线。改动清单等同变更安全决策，须在同一变更中说明理由：

- `openPorts`：各主机对外开放或限定接口开放的端口、`networking.firewall.extraInputRules` / `extraForwardRules` 的每一行，以及自定义 `networking.nftables.tables`。新增端口、规则、table 或主机时须在此登记。
- `baseCaches`：受信任二进制缓存与签名公钥。任一项都能向系统导入任意 store 路径。
- `sharedUserDirs`、`sharedUserFiles`、`sharedSystemDirs`、`sharedSystemFiles`：允许非 `0700`/`0600` 的持久化路径及其预期权限；未列入白名单的路径默认须为 `0700`（目录）或 `0600`（文件）。
- `kernelSysctl`、`blockedModules`：每台主机的内核参数基线与禁用内核模块。
