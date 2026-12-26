{ lib }:
let
  vars = import ../vars;

  openPorts = {
    argus = {
      tcp = [ 233 ];
      udp = [ 5353 ];
      interfaces.eth0 = {
        tcp = [
          53
          3000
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
      filterForward = true;
      rules = [ ''iifname "eth0" meta l4proto tcp ct status dnat accept'' ];
      forwardRules = [ ''iifname "eth0" accept'' ];
    };
    echo = {
      tcp = [ 233 ];
      udp = [ 5353 ];
    };
    hermes = {
      tcp = [ 233 ];
      udp = [ 5353 ];
    };
    hydra = {
      tcp = [ 233 ];
      udp = [ 5353 ];
      interfaces.eth0.tcp = [
        3430
        7890
        9090
      ];
      nftables.magpie-web = {
        family = "inet";
        enable = true;
        lines = [
          "chain prerouting {"
          "type nat hook prerouting priority dstnat; policy accept;"
          ''iifname "eth0" ip daddr 10.10.10.254 tcp dport 80 redirect to :3430''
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
        445
        3430
      ];
      udp = [ 5353 ];
    };
  };

  # 未列於此清單的持久化路徑預設皆須為 0700(目錄)或 0600(檔案)。
  sharedUserDirs = {
    ".cache/fontconfig" = "0755";
    ".config/btop" = "0755";
    ".local/state/home-manager" = "0755";
  };
  sharedUserFiles = { };
  sharedSystemDirs = {
    "/var/lib/fwupd" = "0755";
    "/var/lib/lastlog" = "0755";
    "/var/lib/logrotate" = "0755";
    "/var/lib/nixos" = "0755";
    "/var/lib/noctalia-greeter" = "0750";
    "/var/lib/power-profiles-daemon" = "0755";
    "/var/lib/systemd" = "0755";
    "/var/lib/upower" = "0755";
    "/var/log" = "0755";
    "/var/tmp" = "1777";
  };
  sharedSystemFiles = {
    "/etc/machine-id" = "0644";
  };

  # StateDirectory 定義在上游套件 unit(不在 NixOS serviceConfig)且對應私密目錄的服務。
  packagedStateServices = {
    bluetooth = "/var/lib/bluetooth";
    fail2ban = "/var/lib/fail2ban";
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

  baseCaches = {
    substituters = [ "https://cache.nixos.org/" ];
    keys = [ "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=" ];
  };

  sorted = list: lib.sort lib.lessThan (lib.unique list);
  linesOf = text: lib.filter (l: l != "") (map lib.trim (lib.splitString "\n" text));
  nftable = table: {
    inherit (table) family enable;
    lines = linesOf (table.content or "");
  };
in
{
  agent-trust =
    { config, ... }:
    let
      hm = config.home-manager.users.${vars.username};
      asCommand =
        v:
        if v == null then
          ""
        else if builtins.isAttrs v then
          if (v.expansion or null) == null then "" else v.expansion
        else
          toString v;
      sources = {
        "environment.shellAliases" = config.environment.shellAliases;
        "programs.fish.shellAliases" = config.programs.fish.shellAliases;
        "programs.fish.shellAbbrs" = config.programs.fish.shellAbbrs;
        "hm.home.shellAliases" = hm.home.shellAliases;
        "hm.programs.bash.shellAliases" = hm.programs.bash.shellAliases;
        "hm.programs.fish.shellAliases" = hm.programs.fish.shellAliases;
        "hm.programs.fish.shellAbbrs" = hm.programs.fish.shellAbbrs;
        "hm.programs.zsh.shellAliases" = hm.programs.zsh.shellAliases;
      };
      commands = lib.concatMapAttrs (
        source: entries:
        lib.mapAttrs' (name: value: lib.nameValuePair "${source}.${name}" (asCommand value)) entries
      ) sources;
      bypasses =
        cmd: lib.hasInfix "dangerously-skip-permissions" cmd || lib.hasInfix "bypassPermissions" cmd;
    in
    {
      expr = lib.filterAttrs (_: bypasses) commands;
      expected = { };
    };

  boot-and-accounts =
    { config, ... }:
    let
      loader = config.boot.loader.systemd-boot;
      inherit (config.boot) lanzaboote;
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
        config.boot.loader.generic-extlinux-compatible.enable
        config.boot.loader.grub.enable
        config.boot.loader.systemd-boot.enable
        config.boot.lanzaboote.enable
      ];
      expected = 1;
    };

  daemon-access =
    { config, ... }:
    {
      expr = config.nix.settings.allowed-users;
      expected = [ "@wheel" ];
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
          filterForward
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
        filterForward = ports.filterForward or false;
        allowedTCPPortRanges = [ ];
        allowedUDPPortRanges = [ ];
        nftablesEnabled = true;
        interfaces = lib.mapAttrs (_: i: {
          tcp = sorted (i.tcp or [ ]);
          udp = sorted (i.udp or [ ]);
          ranges = [ ];
        }) (ports.interfaces or { });
        trustedInterfaces = [ "lo" ];
        tcp = sorted ports.tcp;
        udp = sorted ports.udp;
        rules = ports.rules or [ ];
        forwardRules = ports.forwardRules or [ ];
        nftables = ports.nftables or { };
      };
    };

  kernel =
    host@{ config, ... }:
    let
      expectedSysctl = kernelSysctl // lib.optionalAttrs config.networking.enableIPv6 kernelSysctlIPv6;
      modprobeLines = linesOf config.boot.extraModprobeConfig;
      blocked =
        module:
        lib.elem module config.boot.blacklistedKernelModules
        && lib.any (
          line: lib.hasPrefix "install ${module} " line && lib.hasSuffix "/bin/false" line
        ) modprobeLines;
    in
    {
      expr = {
        sysctl = lib.mapAttrs (key: _: config.boot.kernel.sysctl.${key} or null) expectedSysctl;
        modules = lib.genAttrs blockedModules blocked;
        params = lib.all (param: lib.elem param config.boot.kernelParams) [
          "slab_nomerge"
          "page_alloc.shuffle=1"
        ];
        inherit (config.security) allowUserNamespaces protectKernelImage;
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

  mdns =
    { config, ... }:
    {
      expr =
        !config.services.avahi.enable
        || (config.services.avahi.settings.publish.disable-user-service-publishing or false);
      expected = true;
    };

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

  # 僅比對是否為 null,避免測試失敗時於輸出中印出密碼或雜湊。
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

      nonIntermediate = builtins.filter (e: e.how != "_intermediate");
      modes = key: entries: lib.listToAttrs (map (e: lib.nameValuePair e.${key} e.mode) entries);

      userDirs = modes "directory" (nonIntermediate user.directories);
      userFiles = modes "file" user.files;
      systemDirs = modes "directory" (nonIntermediate preserved.directories);
      systemFiles = modes "file" preserved.files;

      sharedUserDirMap = lib.mapAttrs' (d: mode: lib.nameValuePair "${home}/${d}" mode) sharedUserDirs;
      sharedUserFileMap = lib.mapAttrs' (f: mode: lib.nameValuePair "${home}/${f}" mode) sharedUserFiles;
    in
    {
      expr = userDirs // userFiles // systemDirs // systemFiles;
      expected =
        lib.mapAttrs (path: _: sharedUserDirMap.${path} or "0700") userDirs
        // lib.mapAttrs (path: _: sharedUserFileMap.${path} or "0600") userFiles
        // lib.mapAttrs (path: _: sharedSystemDirs.${path} or "0700") systemDirs
        // lib.mapAttrs (path: _: sharedSystemFiles.${path} or "0600") systemFiles;
    };

  samba =
    { config, ... }:
    let
      cfg = config.services.samba;
      global = cfg.settings.global;
      shares = removeAttrs cfg.settings [ "global" ];
    in
    {
      expr = lib.optionalAttrs cfg.enable {
        nmbd = cfg.nmbd.enable;
        winbindd = cfg.winbindd.enable;
        inherit (global)
          security
          "invalid users"
          "map to guest"
          "disable netbios"
          "server smb transports"
          "server min protocol"
          "server smb encrypt"
          ;
        guestShares = lib.filterAttrs (_: share: (share."guest ok" or "no") != "no") shares;
      };
      expected = lib.optionalAttrs cfg.enable {
        nmbd = false;
        winbindd = false;
        security = "user";
        "invalid users" = [ "root" ];
        "map to guest" = "never";
        "disable netbios" = "yes";
        "server smb transports" = "445";
        "server min protocol" = "SMB3";
        "server smb encrypt" = "required";
        guestShares = { };
      };
    };

  sops-key =
    { config, ... }:
    {
      expr = {
        inherit (config.sops.age) keyFile sshKeyPaths generateKey;
        gnupgHome = config.sops.gnupg.home;
        gnupgSshKeyPaths = config.sops.gnupg.sshKeyPaths;
      };
      expected = {
        keyFile = null;
        sshKeyPaths = [ "/persistent/home/${vars.username}/.ssh/id_ed25519" ];
        generateKey = false;
        gnupgHome = null;
        gnupgSshKeyPaths = [ ];
      };
    };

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

  ssh-bruteforce =
    { config, ... }:
    let
      needsFail2ban = config.services.openssh.enable;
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

      preservedDirs = config.preservation.preserveAt."/persistent".directories or [ ];
      privateSystemDirs = map (e: e.directory) (
        builtins.filter (e: e.how != "_intermediate" && !(sharedSystemDirs ? ${e.directory})) preservedDirs
      );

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

  # TPM2 無 PIN 主機不得自動登入。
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

  unprivileged-port-start =
    { config, ... }:
    {
      expr = config.boot.kernel.sysctl."net.ipv4.ip_unprivileged_port_start" or null;
      expected = null;
    };
}
