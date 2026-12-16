{ lib }:
let
  vars = import ../vars;

  # 全主機皆含 sshd 與 mDNS;interfaces 為介面限定埠,rules 與 forwardRules 為
  # extraInputRules / extraForwardRules,nftables 為自訂 tables。
  openPorts = {
    argus = {
      tcp = [ 233 ];
      udp = [ 5353 ];
      # AdGuard Home 僅區網開放。
      interfaces.eth0 = {
        tcp = [
          53
          80
        ];
        udp = [ 53 ];
      };
    };
    charon = {
      tcp = [ 233 ];
      udp = [ 5353 ];
      interfaces.eth0.tcp = [
        7890
        9090
      ];
      # mihomo 的 auto-redirect 把閘道客戶端的 TCP 轉進本機臨時埠。
      rules = [ ''iifname "eth0" meta l4proto tcp ct status dnat accept'' ];
    };
    hermes = {
      tcp = [ 233 ];
      udp = [ 5353 ];
    };
    hydra = {
      tcp = [ 233 ];
      udp = [ 5353 ];
      # magpie 監聽 3430(80 由 nftables redirect 轉入,轉入後仍經 input 過濾);與 mihomo 均限 eth0。
      interfaces.eth0.tcp = [
        3430
        7890
        9090
      ];
      # magpie 的 80→3430 NAT 規則(prerouting 用 redirect,output 用 dnat 保留 10.10.10.254)。
      nftables.magpie-web = {
        family = "inet";
        enable = true;
        lines = [
          "chain prerouting {"
          "type nat hook prerouting priority dstnat; policy accept;"
          "ip daddr 10.10.10.254 tcp dport 80 redirect to :3430"
          "}"
          "chain output {"
          "type nat hook output priority dstnat; policy accept;"
          "ip daddr 10.10.10.254 tcp dport 80 dnat to 10.10.10.254:3430"
          "}"
        ];
      };
    };
    selene = {
      tcp = [
        233
        # dsh 網頁介面(綁定區網)。
        3080
      ];
      udp = [ 5353 ];
    };
  };

  # 含憑證、登入狀態或歷史紀錄;持久化時須只限本人讀取。
  privateDirs = [
    # 憑證與金鑰
    ".android"
    ".config/1Password"
    ".config/gh"
    ".gnupg"
    ".local/share/com.yubico.yubioath"
    ".local/share/keyrings"
    ".local/share/pki"
    ".pki"
    ".ssh"

    # Shell 與開發工具
    ".cache/nix"
    ".cache/zsh"
    ".cargo"
    ".config/Code"
    ".config/fish"
    ".config/zed"
    ".local/share/atuin"
    ".local/share/direnv"
    ".local/share/fish"
    ".local/share/nix"
    ".local/share/zed"
    ".local/share/zoxide"
    ".local/state/lazygit"
    ".local/state/zsh"
    ".vscode"
    ".vscode-shared"
    "nixos-config"

    # AI 工具
    ".cache/magpie"
    ".claude"
    ".config/magpie"
    ".dsh"
    ".local/share/magpie"
    ".local/state/magpie"

    # 瀏覽器與通訊
    ".cache/google-chrome"
    ".cache/mozilla"
    ".config/google-chrome"
    ".config/mozilla"
    ".local/share/TelegramDesktop"

    # 桌面環境
    ".cache/noctalia"
    ".cache/thumbnails"
    ".config/dconf"
    ".config/gtk-3.0"
    ".config/luciole"
    ".config/noctalia"
    ".config/pulse"
    ".local/share/fcitx5"
    ".local/share/gvfs-metadata"
    ".local/share/noctalia"
    ".local/state/luciole"
    ".local/state/noctalia"
    ".local/state/wireplumber"
    "Desktop"
    "Documents"
    "Downloads"
    "Music"
    "Pictures"
    "Videos"

    # 遊戲與容器
    ".config/containers/networks"
    ".local/share/Steam"
    ".local/share/containers"
    ".steam"
  ];
  privateFiles = [ ];
  privateSystemDirs = [
    "/etc/NetworkManager/system-connections"
    "/etc/mihomo"
    "/var/lib/NetworkManager"
    "/var/lib/bluetooth"
    "/var/lib/containers"
    "/var/lib/fail2ban"
    "/var/lib/machines"
    "/var/lib/mosdns"
    "/var/lib/private"
    "/var/lib/sbctl"
    "/var/lib/tailscale"
    "/var/lib/vnstat"
  ];
  privateSystemFiles = [ "/etc/ssh/ssh_host_ed25519_key" ];

  # StateDirectory 定義在上游套件 unit(不在 NixOS serviceConfig)且對應私密目錄的服務。
  packagedStateServices = {
    bluetooth = "/var/lib/bluetooth";
    fail2ban = "/var/lib/fail2ban";
    tailscaled = "/var/lib/tailscale";
  };

  kernelSysctl = {
    "dev.tty.ldisc_autoload" = 0;
    "fs.protected_fifos" = 2;
    "fs.protected_hardlinks" = 1;
    "fs.protected_regular" = 2;
    "fs.protected_symlinks" = 1;
    "kernel.dmesg_restrict" = 1;
    "kernel.kexec_load_disabled" = 1;
    "kernel.kptr_restrict" = 2;
    "kernel.perf_event_paranoid" = 2;
    "kernel.unprivileged_bpf_disabled" = 2;
    "kernel.yama.ptrace_scope" = 1;
    "net.core.bpf_jit_harden" = 1;
    "net.ipv4.conf.all.accept_redirects" = 0;
    "net.ipv4.conf.all.secure_redirects" = 0;
    "net.ipv4.conf.all.send_redirects" = 0;
    "net.ipv4.conf.default.accept_redirects" = 0;
    "net.ipv4.conf.default.secure_redirects" = 0;
    "net.ipv4.conf.default.send_redirects" = 0;
    "vm.unprivileged_userfaultfd" = 0;
  };
  kernelSysctlIPv6 = {
    "net.ipv6.conf.all.accept_redirects" = 0;
    "net.ipv6.conf.default.accept_redirects" = 0;
  };
  blockedModules = [
    "esp4"
    "esp6"
    "rds"
    "rxrpc"
    "sctp"
    "tipc"
  ];

  # 受信任快取可匯入任意 store 路徑。
  baseCaches = {
    substituters = [ "https://cache.nixos.org/" ];
    keys = [ "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=" ];
  };

  # 只允許安裝 nixpak 版本;值為套件名稱正規表示式。
  sandboxedApps = {
    chrome = "google-chrome.*";
    firefox = "firefox.*";
    telegram = "telegram-desktop.*";
  };

  sorted = list: lib.sort lib.lessThan (lib.unique list);
  linesOf = text: lib.filter (l: l != "") (map lib.trim (lib.splitString "\n" text));
  nftable = table: {
    inherit (table) family enable;
    lines = linesOf (table.content or "");
  };
  installedPackages =
    config:
    lib.concatLists (
      [ config.environment.systemPackages ]
      ++ map (u: u.packages or [ ]) (lib.attrValues config.users.users)
      ++ map (u: u.home.packages or [ ]) (lib.attrValues config.home-manager.users)
    );
in
{
  # 防止修改核心參數提權;帳號由設定宣告。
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

  # 漏開開機載入程式時建置仍會成功,但系統無法開機。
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

  # btrbk 以自己的帳號經 sudo 呼叫 btrfs,開啟 execWheelOnly 會讓快照失敗。
  btrbk-sudo =
    { config, ... }:
    {
      expr = config.services.btrbk.instances != { } && config.security.sudo.execWheelOnly;
      expected = false;
    };

  # 避免經由 rootful socket 提權。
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
          "docker"
          "podman"
        ];
        dockerSocket = config.virtualisation.podman.dockerSocket.enable;
      };
      expected = {
        groups = [ ];
        dockerSocket = false;
      };
    };

  # 隔離遭入侵的服務帳號。
  daemon-access =
    { config, ... }:
    {
      expr = config.nix.settings.allowed-users;
      expected = [ "@wheel" ];
    };

  # Zed 須明寫 false,因 HM 只合併不刪鍵。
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

  # 啟用沙箱瀏覽器的主機要有 FIDO hidraw 過濾目錄與 udev 規則。
  fido-hidraw =
    { config, ... }:
    let
      enabled =
        (config.desktop'.firefox.enable && config.desktop'.firefox.sandbox)
        || (config.desktop'.chrome.enable && config.desktop'.chrome.sandbox);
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

  firewall =
    { config, ... }:
    let
      fw = config.networking.firewall;
      inherit (config.networking) hostName;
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
        nftablesEnabled = config.networking.nftables.enable;
        interfaces = lib.mapAttrs (_: i: {
          tcp = sorted i.allowedTCPPorts;
          udp = sorted i.allowedUDPPorts;
          ranges = i.allowedTCPPortRanges ++ i.allowedUDPPortRanges;
        }) openOn;
        rules = linesOf fw.extraInputRules;
        forwardRules = linesOf fw.extraForwardRules;
        nftables = lib.mapAttrs (_: nftable) (removeAttrs config.networking.nftables.tables [ "nixos-fw" ]);
        tcp = sorted fw.allowedTCPPorts;
        udp = sorted fw.allowedUDPPorts;
      };
      expected = {
        enable = true;
        allowedTCPPortRanges = [ ];
        allowedUDPPortRanges = [ ];
        nftablesEnabled = true;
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
        forwardRules = ports.forwardRules or [ ];
        nftables = ports.nftables or { };
      };
    };

  # 模組只靠 blacklist 擋不住明確的 modprobe,要同時有 install 規則。
  kernel =
    host@{ config, ... }:
    let
      expectedSysctl = kernelSysctl // lib.optionalAttrs config.networking.enableIPv6 kernelSysctlIPv6;
      blocked =
        module:
        lib.elem module config.boot.blacklistedKernelModules
        && lib.hasInfix "install ${module} " config.boot.extraModprobeConfig;
    in
    {
      expr = {
        sysctl = lib.mapAttrs (key: _: config.boot.kernel.sysctl.${key} or null) expectedSysctl;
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
        sysctl = expectedSysctl;
        modules = lib.genAttrs blockedModules (_: true);
        params = true;
        allowUserNamespaces = true;
        protectKernelImage = false;
        hostOverride = 1;
      };
    };

  # mDNS 只發布主機名稱;使用者程序不得自行廣播服務。
  mdns =
    { config, ... }:
    {
      expr =
        !config.services.avahi.enable
        || (config.services.avahi.settings.publish.disable-user-service-publishing or false);
      expected = true;
    };

  # 攔截上游或模組新增的額外二進位快取。
  nix-caches =
    { config, ... }:
    let
      s = config.nix.settings;
    in
    {
      expr = {
        substituters = sorted (
          s.substituters ++ (s.extra-substituters or [ ]) ++ (s.trusted-substituters or [ ])
        );
        keys = sorted (s.trusted-public-keys ++ (s.extra-trusted-public-keys or [ ]));
      };
      expected = lib.mapAttrs (_: sorted) baseCaches;
    };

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

  # 避免密碼進 /nix/store;僅檢查 null 以免失敗時印出雜湊。
  password-source =
    { config, ... }:
    let
      inline =
        user:
        lib.any (option: user.${option} != null) [
          "hashedPassword"
          "initialHashedPassword"
          "initialPassword"
          "password"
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

  # rootful podman 發布的埠經 DNAT 走 forward 鏈,不受 input 防火牆控管。
  podman-published =
    host:
    let
      extended = host.extendModules {
        modules = [
          {
            services'.podman.enable = true;
          }
        ];
      };
      table = extended.config.networking.nftables.tables.podman-published or null;
    in
    {
      expr = if table == null then null else nftable table;
      expected = {
        family = "inet";
        enable = true;
        lines = [
          "chain forward {"
          "type filter hook forward priority filter; policy accept;"
          "ct status dnat oifname \"podman*\" iifname != \"podman*\" drop"
          "}"
        ];
      };
    };

  # preservation 對未宣告的目錄每次開機都套用 0755。
  private-state =
    { config, ... }:
    let
      preserved =
        config.preservation.preserveAt."/persistent" or {
          directories = [ ];
          files = [ ];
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
        // modes "directory" preserved.directories
        // modes "file" preserved.files;

      wanted =
        lib.genAttrs (map (d: "${home}/${d}") privateDirs ++ privateSystemDirs) (_: "0700")
        // lib.genAttrs (map (f: "${home}/${f}") privateFiles) (_: "0600")
        // lib.genAttrs privateSystemFiles (_: "0600");
      # 沒有持久化的路徑不會留在磁碟上,不需檢查。
      present = lib.filterAttrs (path: _: actual ? ${path}) wanted;
    in
    {
      expr = lib.mapAttrs (path: _: actual.${path}) present;
      expected = present;
    };

  # 沙箱不得共用 host /dev/shm 或 IPC namespace、不得寫入 dconf 或 host 二進位快取、
  # 不得直接掛載 /doc 根目錄或含書籤的 gtk-3.0 目錄,亦不得以空 TZ 強制切回 UTC。
  sandbox-policy =
    { config, ... }:
    let
      configs = map (p: p.passthru.config) (
        lib.filter (
          p: builtins.isAttrs p && (p ? passthru) && (p.passthru ? config) && (p.passthru.config ? dbus)
        ) (installedPackages config)
      );
      slothText =
        v:
        if builtins.isString v then
          v
        else if builtins.isList v then
          lib.concatMapStringsSep " -> " slothText v
        else if builtins.isAttrs v then
          if (v.type or null) == "mkdir" then
            slothText v.dir
          else if (v.type or null) == "concat" then
            "${slothText v.a}${slothText v.b}"
          else if (v.type or null) == "env" then
            "$${v.key}"
          else
            ""
        else
          "";
      policy =
        cfg:
        let
          rwPaths = map slothText (cfg.bubblewrap.bind.rw or [ ]);
          roPaths = map slothText (cfg.bubblewrap.bind.ro or [ ]);
        in
        {
          hostShm = lib.elem "/dev/shm" (cfg.bubblewrap.bind.dev or [ ]);
          privateDev = cfg.bubblewrap.apivfs.dev or false;
          shareIpc = cfg.bubblewrap.shareIpc or false;
          dconf = cfg.dbus.policies."ca.desrt.dconf" or null;
          tzSet = (cfg.bubblewrap.env or { }) ? TZ;
          docRootRw = lib.elem "$XDG_RUNTIME_DIR/doc" rwPaths;
          hostCachesRw = lib.any (
            p:
            lib.elem p [
              "$XDG_CACHE_HOME/fontconfig"
              "$XDG_CACHE_HOME/mesa_shader_cache"
            ]
          ) rwPaths;
          gtk3DirRo = lib.elem "$XDG_CONFIG_HOME/gtk-3.0" roPaths;
        };
    in
    {
      expr = map policy configs;
      expected = map (_: {
        hostShm = false;
        privateDev = true;
        shareIpc = false;
        dconf = null;
        tzSet = false;
        docRootRw = false;
        hostCachesRw = false;
        gtk3DirRo = false;
      }) configs;
    };

  # 換回原始套件時就會失敗。
  sandboxed-apps =
    { config, ... }:
    let
      nameOf = p: if builtins.isAttrs p && p ? name then p.name else builtins.baseNameOf (toString p);
      names = map nameOf (installedPackages config);
      unsandboxed =
        pattern:
        lib.filter (name: builtins.match pattern name != null && !lib.hasPrefix "nixpak-" name) names;
    in
    {
      expr = lib.mapAttrs (_: unsandboxed) sandboxedApps;
      expected = lib.mapAttrs (_: _: [ ]) sandboxedApps;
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

  # 遠端部署主機（server profile 或 rootLogin）須封禁 SSH 失敗;
  # jail 也須監看實際 sshd 埠(預設 jail.conf 只封鎖 22)。
  ssh-bruteforce =
    { config, ... }:
    let
      needsFail2ban = config.profiles'.server.enable || config.services'.openssh.rootLogin;
      enabled = config.services.fail2ban.enable;
    in
    {
      expr = {
        covered = !needsFail2ban || enabled;
        jailPort = if enabled then config.services.fail2ban.jails.sshd.settings.port or null else null;
        jailFilter = if enabled then config.services.fail2ban.jails.sshd.settings.filter or null else null;
      };
      expected = {
        covered = true;
        jailPort =
          if enabled then lib.concatMapStringsSep "," toString config.services.openssh.ports else null;
        jailFilter = if enabled then "sshd[mode=aggressive, publickey=any]" else null;
      };
    };

  # systemd StateDirectory 與 ConfigurationDirectory 啟動時會重設目錄權限,覆蓋 preservation 宣告。
  state-directory-modes =
    { config, ... }:
    let
      toList =
        value:
        lib.filter (s: s != "") (
          lib.splitString " " (
            if builtins.isList value then lib.concatStringsSep " " value else toString value
          )
        );

      normalisePath =
        prefix: dir:
        let
          base = builtins.head (lib.splitString ":" dir);
        in
        if lib.hasPrefix "/" base then base else "${prefix}/${base}";

      isPrivatePath = path: lib.any (p: path == p || lib.hasPrefix "${p}/" path) privateSystemDirs;

      normaliseMode =
        mode:
        let
          s = toString mode;
        in
        if lib.hasPrefix "0" s then s else "0${s}";

      stateServices = lib.filterAttrs (
        name: service:
        let
          cfg = service.serviceConfig;
          stateDirectories = toList (cfg.StateDirectory or "");
        in
        service.enable
        && (
          lib.any (dir: isPrivatePath (normalisePath "/var/lib" dir)) stateDirectories
          || ((packagedStateServices ? ${name}) && isPrivatePath packagedStateServices.${name})
        )
      ) config.systemd.services;

      configServices = lib.filterAttrs (
        _: service:
        let
          cfg = service.serviceConfig;
          configDirectories = toList (cfg.ConfigurationDirectory or "");
        in
        service.enable && lib.any (dir: isPrivatePath (normalisePath "/etc" dir)) configDirectories
      ) config.systemd.services;
    in
    {
      expr = {
        state = lib.mapAttrs (
          _: service: normaliseMode (service.serviceConfig.StateDirectoryMode or "0755")
        ) stateServices;
        configuration = lib.mapAttrs (
          _: service: normaliseMode (service.serviceConfig.ConfigurationDirectoryMode or "0755")
        ) configServices;
      };
      expected = {
        state = lib.mapAttrs (_: _: "0700") stateServices;
        configuration = lib.mapAttrs (_: _: "0700") configServices;
      };
    };

  # TPM2 無 PIN 主機不得自動登入;睡眠前鎖定由 Noctalia 設定。
  tpm2-unlock =
    { config, ... }:
    let
      enabled = config.hardware'.disko.luks.tpm2.enable;
    in
    {
      expr = lib.optionalAttrs enabled {
        autoLogin = {
          greetd =
            config.services.greetd.enable && (config.services.greetd.settings.initial_session or null) != null;
          displayManager = config.services.displayManager.autoLogin.enable or false;
          getty = (config.services.getty.autologinUser or null) != null;
        };
      };
      expected = lib.optionalAttrs enabled {
        autoLogin = {
          greetd = false;
          displayManager = false;
          getty = false;
        };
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
          PrivateNetwork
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
        PrivateNetwork = true;
        PrivateTmp = true;
        ProtectKernelModules = true;
        ProtectSystem = "strict";
        ProtectHome = false;
        ProcSubset = "all";
        CapabilityBoundingSet = [ "" ];
        ReadWritePaths = [
          user.home
        ]
        ++ lib.optional config.hardware'.persistence.enable "/persistent"
        ++ lib.optional config.hardware'.disko.games.enable "/games";
        RestrictAddressFamilies = [ "AF_UNIX" ];
        RemoveIPC = false;
      };
    };

  # 不得為單一服務調降全系統的特權埠門檻;需要 80 的服務改用 nftables redirect。
  unprivileged-port-start =
    { config, ... }:
    {
      expr = config.boot.kernel.sysctl."net.ipv4.ip_unprivileged_port_start" or null;
      expected = null;
    };
}
