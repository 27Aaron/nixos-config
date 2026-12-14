{ lib }:
let
  vars = import ../vars;

  # 各主機對外連接埠清單(全主機皆含 sshd 與 mDNS);interfaces 為介面限定埠,rules 為 extraInputRules。
  openPorts = {
    hermes = {
      tcp = [ 233 ];
      udp = [ 5353 ];
      # 供 rootful podman 橋接網路的 aardvark-dns 回應查詢。
      interfaces."podman*" = {
        tcp = [ 53 ];
        udp = [ 53 ];
      };
    };
    charon = {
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
        # dsh 網頁介面(綁定區網)。
        3080
      ];
      udp = [ 5353 ];
    };
    argus = {
      tcp = [ 233 ];
      udp = [ 5353 ];
      # AdGuard Home 的 DNS 與網頁只對區網介面開放。
      interfaces.eth0 = {
        tcp = [
          53
          80
        ];
        udp = [ 53 ];
      };
    };
    hydra = {
      tcp = [
        233
        # magpie 監聽 3430;80 由 nftables redirect 轉入,不經 input 過濾。
        3430
        7890
        9090
      ];
      udp = [
        41641
        5353
      ];
      # node_exporter 僅對 tailnet 開放。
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
    ".local/share/containers"
    ".local/share/fish"
    ".local/state/zsh"
    ".cache/zsh"
    ".cache/thumbnails"
    ".cache/nix"
    ".config/dconf"
    ".config/fcitx5"
    ".local/share/fcitx5"
    ".local/share/zoxide"
    ".local/share/com.yubico.yubioath"
    ".config/noctalia"
    ".local/state/noctalia"
    ".local/share/noctalia"
    ".cache/noctalia"
    ".local/share/gvfs-metadata"
    ".local/share/nautilus"
    ".config/pulse"
    ".local/state/wireplumber"
    ".cargo"
    ".local/share/Steam"
    ".steam"
    "nixos-config"
  ];
  privateFiles = [ ];
  privateSystemDirs = [
    "/var/lib/bluetooth"
    "/var/lib/containers"
    "/var/lib/fail2ban"
    "/var/lib/machines"
    "/var/lib/private"
    "/var/lib/sbctl"
    "/var/lib/tailscale"
    "/var/lib/vnstat"
    "/etc/NetworkManager/system-connections"
    "/etc/mihomo"
    "/var/lib/mosdns"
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

  # 受信任快取可匯入任意 store 路徑;新增須同步更新對應模組與此處。
  baseCaches = {
    substituters = [ "https://cache.nixos.org/" ];
    keys = [ "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=" ];
  };
  numtideCache = {
    substituters = [ "https://cache.numtide.com" ];
    keys = [ "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=" ];
  };

  # 必須包在 nixpak 沙箱裡安裝的程式,值為比對套件名稱的正規表示式。
  sandboxedApps = {
    chrome = "google-chrome.*";
    firefox = "firefox.*";
    nagram = "nagram.*";
  };

  sorted = list: lib.sort lib.lessThan (lib.unique list);
in
{
  # trusted-users 可關閉簽章並匯入任意 store 路徑,等同免密碼 root。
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

  # 僅 @wheel(與 root)可連線 daemon,隔離遭入侵的服務帳號。
  daemon-access =
    { config, ... }:
    {
      expr = config.nix.settings.allowed-users;
      expected = [ "@wheel" ];
    };

  # 攔截上游新增的快取;numtide 僅限啟用 llm-agents 的主機。
  nix-caches =
    { config, ... }:
    let
      s = config.nix.settings;
      usesLlmAgents = config.development'.claude-code.enable || config.development'.dsh.enable;
      expectedCaches = {
        substituters = baseCaches.substituters ++ lib.optionals usesLlmAgents numtideCache.substituters;
        keys = baseCaches.keys ++ lib.optionals usesLlmAgents numtideCache.keys;
      };
    in
    {
      expr = {
        substituters = sorted (
          s.substituters ++ (s.extra-substituters or [ ]) ++ (s.trusted-substituters or [ ])
        );
        keys = sorted (s.trusted-public-keys ++ (s.extra-trusted-public-keys or [ ]));
      };
      expected = lib.mapAttrs (_: sorted) expectedCaches;
    };

  # 僅 rootLogin 主機允許 root,全主機限公鑰登入;繞過 services'.openssh 亦會失敗。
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

  # 遠端部署主機須封禁 SSH 失敗;jail 也須監看實際 sshd 埠(預設 jail.conf 只封鎖 22)。
  ssh-bruteforce =
    { config, ... }:
    let
      enabled = config.services'.fail2ban.enable;
    in
    {
      expr = {
        serverCovered = !config.profiles'.server.enable || enabled;
        jailPort = if enabled then config.services.fail2ban.jails.sshd.settings.port or null else null;
      };
      expected = {
        serverCovered = true;
        jailPort =
          if enabled then lib.concatMapStringsSep "," toString config.services.openssh.ports else null;
      };
    };

  # 不得為單一服務調降全系統的特權埠門檻;需要 80 的服務改用 nftables redirect。
  unprivileged-port-start =
    { config, ... }:
    {
      expr = config.boot.kernel.sysctl."net.ipv4.ip_unprivileged_port_start" or null;
      expected = null;
    };

  # mDNS 只發布主機名稱;使用者程序不得自行廣播服務。
  mdns =
    { config, ... }:
    {
      expr = lib.optionalAttrs config.services'.avahi.enable (
        config.services.avahi.settings.publish.disable-user-service-publishing or null
      );
      expected = lib.optionalAttrs config.services'.avahi.enable true;
    };

  firewall =
    { config, ... }:
    let
      fw = config.networking.firewall;
      inherit (config.networking) hostName;
      # 忽略未開埠的介面宣告。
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

  # 每臺主機恰好一個開機載入程式;漏開時建置仍會成功,但系統無法開機。
  bootloader =
    { config, ... }:
    {
      expr = lib.count (enabled: enabled) [
        config.boot.loader.grub.enable
        config.boot.loader.systemd-boot.enable
        config.boot.lanzaboote.enable
      ];
      expected = 1;
    };

  # 停用開機編輯器(防止修改核心參數提權),且帳號僅由設定宣告。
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

  # 密碼須由 sops 解密而非寫入設定(避免進 /nix/store);僅檢查是否為 null 以免失敗時印出雜湊。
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

  # sops 僅以使用者 SSH 金鑰解密,不留獨立金鑰檔。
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

  # 避免經由 rootful socket 提權:登入帳號不加入 podman/docker 群組,亦不開 /run/docker.sock。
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
        # 這兩項不在 nixpkgs 的預設核心設定內,須由模組補上。
        params = lib.all (param: lib.elem param config.boot.kernelParams) [
          "slab_nomerge"
          "page_alloc.shuffle=1"
        ];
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
        params = true;
        allowUserNamespaces = true;
        protectKernelImage = false;
        hostOverride = 1;
      };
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

  # 維持編輯器信任確認且代理不略過權限檢查;Zed 須明寫 false(HM 只合併不刪鍵)。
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
          workspaceTrust = vscode.profiles.default.userSettings."security.workspace.trust.enabled" or null;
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
