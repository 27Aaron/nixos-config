{ lib }:
let
  vars = import ../vars;

  # 各主機對外開放的連接埠。服務新開了埠,要在這裡登記才能通過測試。
  # 每臺都開 sshd 與 avahi 的 mDNS。interfaces 是只對特定介面開的埠,rules 是
  # extraInputRules 的每一行。
  openPorts = {
    hermes = {
      tcp = [ 233 ];
      udp = [ 5353 ];
      # podman 模組只對 rootful 容器的橋接網路開放,讓 aardvark-dns 能回應。
      interfaces."podman*" = {
        tcp = [ 53 ];
        udp = [ 53 ];
      };
    };
    janus = {
      tcp = [
        233
        7890
        9090
      ];
      udp = [ 5353 ];
      # mihomo 的 auto-redirect 把閘道客戶端的 TCP 轉進本機臨時埠。
      rules = [ "ct status dnat accept" ];
    };
    selene = {
      tcp = [
        233
        # dsh 的網頁介面綁定 LAN 位址,讓其他機器能連上。
        3080
      ];
      udp = [ 5353 ];
    };
    iris = {
      tcp = [
        53
        233
        80
      ];
      udp = [
        53
        5353
      ];
    };
    hydra = {
      tcp = [
        80
        233
        7890
        9090
      ];
      udp = [
        41641
        5353
      ];
      # node_exporter 只對 tailnet 開放,由 services'.node-exporter 負責。
      interfaces.tailscale0 = {
        tcp = [ 9100 ];
      };
    };
  };

  # 存放金鑰、登入狀態或歷史紀錄的路徑;有持久化就必須只限本人讀取。
  privateDirs = [
    ".ssh"
    ".gnupg"
    ".android"
    ".config/gh"
    ".claude"
    ".dsh"
    ".config/Claude"
    ".config/@deepseek-ai/dsh-desktop"
    ".config/magpie"
    ".cache/magpie"
    ".local/share/magpie"
    ".local/state/magpie"
    ".config/mozilla"
    ".cache/mozilla"
    ".config/google-chrome"
    ".cache/google-chrome"
    ".pki"
    ".local/share/pki"
    ".config/Code"
    ".config/1Password"
    ".local/share/zed"
    ".local/share/keyrings"
    ".local/share/NagramDesktop"
    ".atuin"
    ".local/share/atuin"
    ".local/share/containers"
    ".local/share/fish"
    ".local/state/zsh"
    ".cache/zsh"
    ".cache/thumbnails"
    ".cargo"
    ".local/share/Steam"
    ".steam"
    "nixos-config"
  ];
  privateFiles = [ ".claude.json" ];
  privateSystemDirs = [
    "/var/lib/bluetooth"
    "/var/lib/containers"
    "/var/lib/machines"
    "/var/lib/private"
    "/var/lib/sbctl"
    "/var/lib/tailscale"
    "/etc/NetworkManager/system-connections"
    "/etc/mihomo"
  ];

  kernelSysctl = {
    "kernel.dmesg_restrict" = 1;
    "kernel.kptr_restrict" = 2;
    "kernel.yama.ptrace_scope" = 1;
    "kernel.perf_event_paranoid" = 2;
    "kernel.unprivileged_bpf_disabled" = 2;
    "net.core.bpf_jit_harden" = 1;
    "vm.unprivileged_userfaultfd" = 0;
    "dev.tty.ldisc_autoload" = 0;
    "fs.protected_symlinks" = 1;
    "fs.protected_hardlinks" = 1;
    "fs.protected_fifos" = 2;
    "fs.protected_regular" = 2;
  };
  blockedModules = [
    "esp4"
    "esp6"
    "rxrpc"
    "sctp"
    "rds"
    "tipc"
  ];

  # 每個快取都能把任意 store 路徑送進系統並以 root 執行;新增時要同時改
  # modules/core/nix.nix(或啟用它的模組)與這裡。
  caches = {
    substituters = [
      "https://cache.nixos.org/"
      "https://cache.numtide.com"
    ];
    keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  # 必須包在 nixpak 沙箱裡安裝的程式,值為比對套件名稱的正規表示式。
  sandboxedApps = {
    nagram = "nagram.*";
    firefox = "firefox.*";
    chrome = "google-chrome.*";
  };

  # 以 root 遠端部署、必須開啟 switch 保護的主機。核心、initrd、systemd
  # 或網路設定的變更要在重開機後生效,避免部署途中失聯。
  remoteHosts = [
    "janus"
    "iris"
    "hydra"
  ];

  # 20 GB 磁碟的 VM;store 的緊急回收門檻比桌機低。
  smallDiskHosts = [
    "janus"
    "iris"
    "hydra"
  ];

  sorted = list: lib.sort lib.lessThan (lib.unique list);
in
{
  # 受信任的使用者能停用簽章檢查、匯入任意 store 路徑,等同免密碼 root。
  # 誰能連上 daemon 見下方的 daemon-access。
  nix-trust =
    { config, ... }:
    {
      expr = {
        inherit (config.nix.settings) trusted-users require-sigs;
      };
      expected = {
        trusted-users = [ "root" ];
        require-sigs = true;
      };
    };

  # 只有 wheel 能連上 daemon:服務帳號即使被攻破,也碰不到 daemon 的提權類
  # 漏洞。root 一律可連線。
  daemon-access =
    { config, ... }:
    {
      expr = config.nix.settings.allowed-users;
      expected = [ "@wheel" ];
    };

  # 上游模組或 flake 輸入新增的快取也會被抓到。
  nix-caches =
    { config, ... }:
    let
      s = config.nix.settings;
    in
    {
      expr = {
        substituters = sorted (s.substituters ++ s.extra-substituters ++ s.trusted-substituters);
        keys = sorted (s.trusted-public-keys ++ s.extra-trusted-public-keys);
      };
      expected = lib.mapAttrs (_: sorted) caches;
    };

  # 只有宣告 rootLogin 的主機接受 root;一律只接受公鑰。直接啟用上游
  # services.openssh 而不經 services'.openssh 的主機也會在這裡失敗。
  ssh =
    { config, ... }:
    let
      cfg = config.services.openssh;
    in
    {
      expr = lib.optionalAttrs cfg.enable {
        inherit (cfg.settings)
          PermitRootLogin
          PasswordAuthentication
          KbdInteractiveAuthentication
          X11Forwarding
          ;
      };
      expected = lib.optionalAttrs cfg.enable {
        PermitRootLogin = if config.services'.openssh.rootLogin then "prohibit-password" else "no";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        X11Forwarding = false;
      };
    };

  firewall =
    { config, ... }:
    let
      fw = config.networking.firewall;
      inherit (config.networking) hostName;
      # 宣告了卻沒開任何埠的介面不算。
      openOn = lib.filterAttrs (_: i: lib.any (l: l != [ ]) (lib.attrValues i)) fw.interfaces;
      ports = openPorts.${hostName} or (throw "tests/security.nix: 請在 openPorts 登記 ${hostName} 開放的連接埠");
    in
    {
      expr = {
        inherit (fw)
          enable
          allowedTCPPortRanges
          allowedUDPPortRanges
          trustedInterfaces
          ;
        interfaces = lib.mapAttrs (_: i: {
          tcp = sorted i.allowedTCPPorts;
          udp = sorted i.allowedUDPPorts;
          ranges = i.allowedTCPPortRanges ++ i.allowedUDPPortRanges;
        }) openOn;
        rules = lib.filter (l: l != "") (map lib.trim (lib.splitString "\n" fw.extraInputRules));
        tcp = sorted fw.allowedTCPPorts;
        udp = sorted fw.allowedUDPPorts;
      };
      expected = {
        enable = true;
        allowedTCPPortRanges = [ ];
        allowedUDPPortRanges = [ ];
        interfaces = lib.mapAttrs (_: i: {
          tcp = sorted (i.tcp or [ ]);
          udp = sorted (i.udp or [ ]);
          ranges = [ ];
        }) (ports.interfaces or { });
        # lo 由 NixOS 的防火牆模組預設信任。
        trustedInterfaces = [ "lo" ];
        tcp = sorted ports.tcp;
        udp = sorted ports.udp;
        rules = ports.rules or [ ];
      };
    };

  # systemd-boot 的編輯器能改核心參數(例如 init=/bin/sh),等同免密碼 root;
  # lanzaboote 安裝的 systemd-boot 也一樣。帳號只能由設定宣告。
  boot-and-accounts =
    { config, ... }:
    let
      loader = config.boot.loader.systemd-boot;
      lanzaboote = config.boot.lanzaboote;
    in
    {
      expr = {
        editor = (loader.enable && loader.editor) || (lanzaboote.enable && lanzaboote.settings.editor);
        inherit (config.users) mutableUsers;
      };
      expected = {
        editor = false;
        mutableUsers = false;
      };
    };

  # lanzaboote 的開機計數:三次未到 multi-user 就跳過該 generation。
  boot-counting =
    { config, ... }:
    let
      enabled = config.hardware'.lanzaboote.enable;
    in
    {
      expr = lib.optionalAttrs enabled {
        tries = config.boot.lanzaboote.bootCounting.initialTries;
        after = config.systemd.targets.boot-complete.after;
      };
      expected = lib.optionalAttrs enabled {
        tries = 3;
        after = [ "multi-user.target" ];
      };
    };

  # 密碼不可寫在設定裡(會進所有人可讀的 /nix/store),一律由 sops 在建立
  # 帳號前解密;只比對是否設定,失敗訊息才不會印出雜湊。
  password-source =
    { config, ... }:
    let
      inline =
        user:
        lib.any (option: user.${option} != null) [
          "hashedPassword"
          "password"
          "initialPassword"
          "initialHashedPassword"
        ];
      accounts = [
        "root"
        vars.username
      ];
    in
    {
      expr = lib.genAttrs accounts (
        name:
        let
          user = config.users.users.${name};
        in
        {
          inline = inline user;
          inherit (user) hashedPasswordFile;
        }
      );
      expected = lib.genAttrs accounts (_: {
        inline = false;
        hashedPasswordFile = "/run/secrets-for-users/hashedPassword";
      });
    };

  # sops 只用使用者自己的 SSH 金鑰解密,不再有共用或自動產生的金鑰檔。
  sops-key =
    { config, ... }:
    {
      expr = {
        inherit (config.sops.age) keyFile sshKeyPaths generateKey;
      };
      expected = {
        keyFile = null;
        sshKeyPaths = [ "/persistent/home/${vars.username}/.ssh/id_ed25519" ];
        generateKey = false;
      };
    };

  # btrbk 以自己的帳號經 sudo 呼叫 btrfs,開啟 execWheelOnly 會讓快照失敗。
  btrbk-sudo =
    { config, ... }:
    {
      expr = config.services.btrbk.instances != { } && config.security.sudo.execWheelOnly;
      expected = false;
    };

  # 遠端主機的 switch 若會改動 kernel、initrd、systemd 或網路單元,直接
  # 拒絕;改用 boot 後重開機,避免部署途中失聯。
  switch-inhibitors =
    { config, ... }:
    let
      expectedOn = lib.elem config.networking.hostName remoteHosts;
      inhibitors = config.system.switch.inhibitors;
      critical = [
        "kernel"
        "kernel-params"
        "kernel-modules"
        "initrd"
        "systemd"
      ];
    in
    {
      expr = {
        enabled = inhibitors ? "kernel";
        missing = lib.filter (name: !(inhibitors ? ${name})) critical;
        network = lib.any (name: lib.hasPrefix "systemd/network" name) (builtins.attrNames inhibitors);
      };
      expected = {
        enabled = expectedOn;
        missing = if expectedOn then [ ] else critical;
        network = expectedOn;
      };
    };

  # 排程清理之外,store 低於 min-free 時自動回收,max-free 是回收目標;
  # 開機時清掉中斷的 build 目錄。
  nix-store-floor =
    { config, ... }:
    let
      small = lib.elem config.networking.hostName smallDiskHosts;
      settings = config.nix.settings;
    in
    {
      expr = {
        min-free = settings."min-free";
        max-free = settings."max-free";
        builds = lib.any (rule: lib.hasPrefix "D! /nix/var/nix/builds " rule) config.systemd.tmpfiles.rules;
      };
      expected = {
        min-free = if small then "2G" else "20G";
        max-free = if small then "5G" else "50G";
        builds = true;
      };
    };

  # 回收桶清理只碰使用者資料;沙箱限制它載入模組、開裝置或使用網路。
  trash-hardening =
    { config, ... }:
    let
      enabled = config.desktop'.trash.enable;
      user = config.users.users.${vars.username};
      unit = config.systemd.services.trash-empty.serviceConfig;
    in
    {
      expr = lib.optionalAttrs enabled {
        inherit (unit)
          NoNewPrivileges
          PrivateDevices
          PrivateTmp
          ProtectKernelModules
          ProtectSystem
          ProtectHome
          ProcSubset
          CapabilityBoundingSet
          ReadWritePaths
          RestrictAddressFamilies
          RemoveIPC
          ;
      };
      expected = lib.optionalAttrs enabled {
        NoNewPrivileges = true;
        PrivateDevices = true;
        PrivateTmp = true;
        ProtectKernelModules = true;
        ProtectSystem = "strict";
        ProtectHome = false;
        ProcSubset = "all";
        CapabilityBoundingSet = [ "" ];
        ReadWritePaths = [
          user.home
          "/persistent"
        ];
        RestrictAddressFamilies = [ "AF_UNIX" ];
        RemoveIPC = false;
      };
    };

  # 鍵盤背光服務必須載入 acpi_call 並寫入 /proc/acpi/call;只保留這個
  # capability 與 module syscall,其餘沙箱照舊。
  keyboard-backlight-hardening =
    { config, ... }:
    let
      enabled = config.networking.hostName == "hermes";
      unit = config.systemd.services.keyboard-backlight-off.serviceConfig;
    in
    {
      expr = lib.optionalAttrs enabled {
        inherit (unit)
          NoNewPrivileges
          PrivateDevices
          PrivateTmp
          ProtectKernelModules
          ProtectKernelTunables
          ProtectSystem
          ProtectHome
          ProcSubset
          CapabilityBoundingSet
          RestrictAddressFamilies
          SystemCallFilter
          ;
      };
      expected = lib.optionalAttrs enabled {
        NoNewPrivileges = true;
        PrivateDevices = true;
        PrivateTmp = true;
        ProtectKernelModules = false;
        ProtectKernelTunables = false;
        ProtectSystem = "strict";
        ProtectHome = true;
        ProcSubset = "all";
        CapabilityBoundingSet = [ "CAP_SYS_MODULE" ];
        RestrictAddressFamilies = [ "AF_UNIX" ];
        SystemCallFilter = [
          "@system-service"
          "@module"
          "~@clock @cpu-emulation @debug @mount @obsolete @privileged @raw-io @reboot @swap"
        ];
      };
    };

  # magpie 只寫自己的設定、快取與狀態目錄;沙箱保留網路與這三條路徑。
  magpie-hardening =
    { config, ... }:
    let
      enabled = config.services'.magpie.enable;
      home = config.users.users.${vars.username}.home;
      unit = config.home-manager.users.${vars.username}.systemd.user.services.magpie.Service;
    in
    {
      expr = lib.optionalAttrs enabled {
        inherit (unit)
          NoNewPrivileges
          PrivateDevices
          PrivateTmp
          ProtectSystem
          ProtectHome
          CapabilityBoundingSet
          RestrictAddressFamilies
          ReadWritePaths
          RemoveIPC
          ;
      };
      expected = lib.optionalAttrs enabled {
        NoNewPrivileges = true;
        PrivateDevices = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = "read-only";
        CapabilityBoundingSet = [ "" ];
        RestrictAddressFamilies = [
          "AF_UNIX"
          "AF_INET"
          "AF_INET6"
        ];
        ReadWritePaths = [
          "${home}/.config/magpie"
          "${home}/.cache/magpie"
          "${home}/.local/state/magpie"
        ];
        RemoveIPC = false;
      };
    };

  # dsh-web 是 Node/V8:關閉 W^X 限制,保留 /proc 與網路,只寫 ~/.dsh。
  dsh-web-hardening =
    { config, ... }:
    let
      enabled = config.development'.dsh.web.enable;
      home = config.users.users.${vars.username}.home;
      unit = config.home-manager.users.${vars.username}.systemd.user.services.dsh-web.Service;
    in
    {
      expr = lib.optionalAttrs enabled {
        inherit (unit)
          NoNewPrivileges
          PrivateDevices
          PrivateTmp
          ProtectSystem
          ProtectHome
          MemoryDenyWriteExecute
          ProcSubset
          CapabilityBoundingSet
          RestrictAddressFamilies
          ReadWritePaths
          RemoveIPC
          ;
      };
      expected = lib.optionalAttrs enabled {
        NoNewPrivileges = true;
        PrivateDevices = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = "read-only";
        MemoryDenyWriteExecute = false;
        ProcSubset = "all";
        CapabilityBoundingSet = [ "" ];
        RestrictAddressFamilies = [
          "AF_UNIX"
          "AF_INET"
          "AF_INET6"
        ];
        ReadWritePaths = [ "${home}/.dsh" ];
        RemoveIPC = false;
      };
    };

  # podman 群組能經由 rootful socket 取得 root;docker 群組同理。登入帳號
  # 只用 rootless 容器,不加入這兩個群組,也不開 /run/docker.sock。
  container-socket =
    { config, ... }:
    let
      inGroup =
        group:
        lib.elem group config.users.users.${vars.username}.extraGroups
        || lib.elem vars.username (config.users.groups.${group}.members or [ ]);
    in
    {
      expr = {
        groups = lib.filter inGroup [
          "podman"
          "docker"
        ];
        dockerSocket = config.virtualisation.podman.dockerSocket.enable;
      };
      expected = {
        groups = [ ];
        dockerSocket = false;
      };
    };

  # core/ 的模組一律生效,不提供 enable;出現 enable 就代表放錯了層級。
  core-no-enable =
    { config, ... }:
    let
      findEnable =
        path: value:
        if builtins.isAttrs value then
          lib.optionals (value ? enable) [ path ]
          ++ lib.concatLists (lib.mapAttrsToList (name: v: findEnable (path ++ [ name ]) v) value)
        else
          [ ];
    in
    {
      expr = findEnable [ ] config.core';
      expected = [ ];
    };

  # 模組只靠 blacklist 擋不住明確的 modprobe,要同時有 install 規則。
  kernel =
    host@{ config, ... }:
    let
      blocked =
        module:
        lib.elem module config.boot.blacklistedKernelModules
        && lib.hasInfix "install ${module} " config.boot.extraModprobeConfig;
    in
    {
      expr = {
        sysctl = lib.mapAttrs (key: _: config.boot.kernel.sysctl.${key} or null) kernelSysctl;
        modules = lib.genAttrs blockedModules blocked;
        # Nix 的建置沙箱需要 user namespaces;休眠需要可寫入的核心映像。
        inherit (config.security) allowUserNamespaces;
        inherit (config.security) protectKernelImage;
        # 一般的主機設定就能覆寫基準,不需要 mkForce。
        hostOverride =
          (host.extendModules {
            modules = [ { boot.kernel.sysctl."fs.protected_regular" = 1; } ];
          }).config.boot.kernel.sysctl."fs.protected_regular";
      };
      expected = {
        sysctl = kernelSysctl;
        modules = lib.genAttrs blockedModules (_: true);
        allowUserNamespaces = true;
        protectKernelImage = false;
        hostOverride = 1;
      };
    };

  # `~/.cache` 整個持久化會留下每個程式一次性的快取;只登記需要的子路徑。
  cache-persistence =
    { config, ... }:
    let
      preserved = config.preservation.preserveAt."/persistent" or { users = { }; };
      user = preserved.users.${vars.username} or { directories = [ ]; };
      home = config.users.users.${vars.username}.home;
      # preservation 會自動補上父目錄,那些不是我們宣告的。
      declared = lib.filter (entry: entry.how != "_intermediate") user.directories;
      directories = map (entry: if builtins.isString entry then entry else entry.directory) declared;
    in
    {
      expr = lib.filter (dir: dir == ".cache" || dir == "${home}/.cache") directories;
      expected = [ ];
    };

  # nix-direnv 3.x 的 GC root 在 direnv 的 layout 目錄;模組把 layout 改到家目錄
  # 快取。不登記的話每次開機都要重建所有專案環境。只有啟用 project-env 而且
  # 持久化的主機需要。
  nix-direnv-cache =
    { config, ... }:
    let
      enabled = config.development'.project-env.enable && config.hardware'.persistence.enable;
      preserved = config.preservation.preserveAt."/persistent" or { users = { }; };
      user = preserved.users.${vars.username} or { directories = [ ]; };
      home = config.users.users.${vars.username}.home;
      declared = lib.filter (entry: entry.how != "_intermediate") user.directories;
      directories = map (entry: if builtins.isString entry then entry else entry.directory) declared;
    in
    {
      expr = lib.optionalAttrs enabled (lib.elem "${home}/.cache/direnv/layouts" directories);
      expected = lib.optionalAttrs enabled true;
    };

  # preservation 對未宣告的目錄每次開機都套用 0755。
  private-state =
    { config, ... }:
    let
      preserved =
        config.preservation.preserveAt."/persistent" or {
          directories = [ ];
          users = { };
        };
      user =
        preserved.users.${vars.username} or {
          directories = [ ];
          files = [ ];
        };
      home = config.users.users.${vars.username}.home;

      modes = key: entries: lib.listToAttrs (map (e: lib.nameValuePair e.${key} e.mode) entries);
      actual =
        modes "directory" user.directories
        // modes "file" user.files
        // modes "directory" preserved.directories;

      wanted =
        lib.genAttrs (map (d: "${home}/${d}") privateDirs ++ privateSystemDirs) (_: "0700")
        // lib.genAttrs (map (f: "${home}/${f}") privateFiles) (_: "0600");
      # 沒有持久化的路徑不會留在磁碟上,不需檢查。
      present = lib.filterAttrs (path: _: actual ? ${path}) wanted;
    in
    {
      expr = lib.mapAttrs (path: _: actual.${path}) present;
      expected = present;
    };

  # 這些程式只能以 nixpak 沙箱版本安裝;換回原始套件時就會失敗。
  sandboxed-apps =
    { config, ... }:
    let
      names = map (p: p.name or "") config.home-manager.users.${vars.username}.home.packages;
      unsandboxed =
        pattern:
        lib.filter (name: builtins.match pattern name != null && !lib.hasPrefix "nixpak-" name) names;
    in
    {
      expr = lib.mapAttrs (_: unsandboxed) sandboxedApps;
      expected = lib.mapAttrs (_: _: [ ]) sandboxedApps;
    };

  # 啟用沙箱瀏覽器的主機要有 FIDO hidraw 過濾目錄與 udev 規則。
  fido-hidraw =
    { config, ... }:
    let
      enabled = config.desktop'.firefox.enable || config.desktop'.chrome.enable;
    in
    {
      expr = lib.optionalAttrs enabled {
        fido = config.desktop'.fido2.enable;
        dir = lib.elem "d /dev/fido-hidraw 0755 root root -" config.systemd.tmpfiles.rules;
        rule = lib.hasInfix "ID_FIDO_TOKEN" config.services.udev.extraRules;
      };
      expected = lib.optionalAttrs enabled {
        fido = true;
        dir = true;
        rule = true;
      };
    };

  # 開啟倉庫不能直接執行程式碼:編輯器保持信任確認,代理不略過權限檢查。
  # Zed 的值要明確寫 false,因為 Home Manager 只會合併、不會刪除既有的鍵。
  editor-and-agent-trust =
    { config, ... }:
    let
      hm = config.home-manager.users.${vars.username};
      zed = hm.programs.zed-editor;
      vscode = hm.programs.vscode;
      aliases = hm.home.shellAliases // hm.programs.fish.shellAliases // hm.programs.zsh.shellAliases;
      bypasses =
        cmd: lib.hasInfix "dangerously-skip-permissions" cmd || lib.hasInfix "bypassPermissions" cmd;
    in
    {
      expr = {
        zed = lib.optionalAttrs zed.enable {
          trust_all_worktrees = zed.userSettings.session.trust_all_worktrees or null;
        };
        vscode = lib.optionalAttrs vscode.enable {
          workspaceTrust = vscode.profiles.default.userSettings."security.workspace.trust.enabled" or true;
        };
        bypassAliases = lib.filterAttrs (_: bypasses) aliases;
      };
      expected = {
        zed = lib.optionalAttrs zed.enable { trust_all_worktrees = false; };
        vscode = lib.optionalAttrs vscode.enable { workspaceTrust = true; };
        bypassAliases = { };
      };
    };
}
