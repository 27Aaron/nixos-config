{
  lib,
  pkgs,
  inputs,
}:
let
  mkNixPak = inputs.nixpak.lib.nixpak {
    inherit (pkgs) lib;
    inherit pkgs;
  };

  mkSandbox =
    specialArgs: modules:
    mkNixPak {
      inherit specialArgs;
      config = { ... }: {
        imports = modules;
      };
    };

  nagram =
    (mkSandbox {
      nagram = inputs.nagram.packages.${pkgs.stdenv.hostPlatform.system}.nagram-desktop;
    } [ ../lib/nixpak/nagram.nix ]).config;

  firefox =
    (mkSandbox {
      firefox = pkgs.firefox;
    } [ ../lib/nixpak/firefox.nix ]).config;

  chrome =
    (mkSandbox {
      google-chrome = pkgs.google-chrome;
    } [ ../lib/nixpak/google-chrome.nix ]).config;

  # sloth 路徑在啟動時才展開;測試比對符號形式,不解析主機實際的家目錄。
  render =
    value:
    if builtins.isString value then
      value
    else if builtins.isList value then
      map render value
    else if value.type == "concat" then
      render value.a + render value.b
    else if value.type == "mkdir" then
      render value.dir
    else if value.type == "env" then
      "$" + value.key + (if value ? "or" then ":-" + render value."or" else "")
    else if value.type == "instanceId" then
      "$instanceId"
    else if value.type == "uid" then
      "$uid"
    else if value.type == "gid" then
      "$gid"
    else
      throw "tests/nixpak.nix: 無法轉換沙箱路徑 ${builtins.toJSON value}";

  paths = values: lib.flatten (map render values);

  # 整個裝置樹、USB 與攝影機節點、uinput 都不該進沙箱;個別裝置由 app 明確
  # 宣告,例如 /dev/shm 與 /dev/dri。
  forbiddenDev =
    path:
    path == "/dev"
    || path == "/dev/input"
    || path == "/dev/uinput"
    || lib.hasPrefix "/dev/video" path
    || lib.hasPrefix "/dev/bus/usb" path;

  # 唯讀也不該看到整個 /sys、system bus、udev、家目錄或 runtime dir;路徑
  # 必須是程式真正需要的子目錄或檔案。
  forbiddenRo =
    path:
    path == "/sys"
    || path == "/run/dbus"
    || path == "/run/udev"
    || path == "/run/user"
    || path == "$HOME"
    || path == "$XDG_RUNTIME_DIR"
    || path == "$XDG_CONFIG_HOME:-$HOME/.config"
    || path == "$XDG_DATA_HOME:-$HOME/.local/share";

  # 寫入面只留程式自己的資料與下載子目錄,不能是整個家目錄、runtime dir
  # 或 store。
  forbiddenRw =
    path:
    path == "/"
    || path == "/tmp"
    || path == "/nix/store"
    || path == "$HOME"
    || path == "$XDG_RUNTIME_DIR"
    || path == "$XDG_CONFIG_HOME:-$HOME/.config"
    || path == "$XDG_DATA_HOME:-$HOME/.local/share"
    || path == "$XDG_CACHE_HOME:-$HOME/.cache";

  # systemd 的使用者管理器能替沙箱外的程式執行指令,secret service 能讀取
  # 所有金鑰;兩者都不該出現在 policy 裡。
  forbiddenBus =
    name:
    name == "*"
    || name == "org.freedesktop.systemd1"
    || lib.hasPrefix "org.freedesktop.systemd1." name
    || name == "org.freedesktop.secrets"
    || lib.hasPrefix "org.freedesktop.secrets." name;

  # 負向斷言:多加一條 bind 就會失敗。sandbox 的回歸通常是放寬路徑,而不是
  # 程式突然不能用。
  binds = cfg: {
    expr = {
      dev = lib.filter forbiddenDev (paths cfg.bubblewrap.bind.dev);
      ro = lib.filter forbiddenRo (paths cfg.bubblewrap.bind.ro);
      rw = lib.filter forbiddenRw (paths cfg.bubblewrap.bind.rw);
    };
    expected = {
      dev = [ ];
      ro = [ ];
      rw = [ ];
    };
  };

  # 不共用 PID、IPC、UTS、cgroup namespace;也沒有 host X11 或 raw
  # PulseAudio socket。PulseAudio 由 gui.nix 以私有目錄綁定。
  namespaces = cfg: {
    expr = {
      inherit (cfg.bubblewrap)
        sharePid
        shareIpc
        shareUts
        shareCgroup
        ;
      inherit (cfg.bubblewrap.sockets) x11 pulse;
    };
    expected = {
      sharePid = false;
      shareIpc = false;
      shareUts = false;
      shareCgroup = false;
      x11 = false;
      pulse = false;
    };
  };

  # 不與啟動器共用 session 或行程樹;子行程在啟動器結束時一起消失。
  session = cfg: {
    expr = {
      inherit (cfg.bubblewrap)
        newSession
        dieWithParent
        sharePgid
        ;
    };
    expected = {
      newSession = true;
      dieWithParent = true;
      sharePgid = false;
    };
  };

  # 環境變數只留程式需要的;host 的 PATH、DISPLAY、agent socket 與 D-Bus
  # 位址都不進沙箱。
  environment = cfg: {
    expr = {
      clearEnv = cfg.bubblewrap.clearEnv;
      missing = lib.filter (name: !(cfg.bubblewrap.env ? ${name})) [
        "HOME"
        "USER"
        "XDG_RUNTIME_DIR"
        "XDG_CACHE_HOME"
        "XDG_CONFIG_HOME"
        "XDG_DATA_HOME"
        "XDG_STATE_HOME"
        "XDG_SESSION_TYPE"
        "XDG_CURRENT_DESKTOP"
        "WAYLAND_DISPLAY"
        "QT_QPA_PLATFORM"
        "FONTCONFIG_FILE"
      ];
      forbidden = lib.filter (name: cfg.bubblewrap.env ? ${name}) [
        "DISPLAY"
        "PATH"
        "SSH_AUTH_SOCK"
        "GPG_AGENT_INFO"
        "DBUS_SESSION_BUS_ADDRESS"
      ];
      values = {
        HOME = render cfg.bubblewrap.env.HOME;
        USER = render cfg.bubblewrap.env.USER;
        XDG_RUNTIME_DIR = render cfg.bubblewrap.env.XDG_RUNTIME_DIR;
        XDG_SESSION_TYPE = render cfg.bubblewrap.env.XDG_SESSION_TYPE;
        XDG_CURRENT_DESKTOP = render cfg.bubblewrap.env.XDG_CURRENT_DESKTOP;
        WAYLAND_DISPLAY = render cfg.bubblewrap.env.WAYLAND_DISPLAY;
        QT_QPA_PLATFORM = render cfg.bubblewrap.env.QT_QPA_PLATFORM;
        NIXOS_OZONE_WL = render cfg.bubblewrap.env.NIXOS_OZONE_WL;
        GTK_USE_PORTAL = render cfg.bubblewrap.env.GTK_USE_PORTAL;
        TZ = render cfg.bubblewrap.env.TZ;
      };
    };
    expected = {
      clearEnv = true;
      missing = [ ];
      forbidden = [ ];
      values = {
        HOME = "$HOME";
        USER = "$USER";
        XDG_RUNTIME_DIR = "$XDG_RUNTIME_DIR";
        XDG_SESSION_TYPE = "wayland";
        XDG_CURRENT_DESKTOP = "$XDG_CURRENT_DESKTOP:-niri";
        WAYLAND_DISPLAY = "$WAYLAND_DISPLAY:-wayland-0";
        QT_QPA_PLATFORM = "wayland";
        NIXOS_OZONE_WL = "1";
        GTK_USE_PORTAL = "1";
        TZ = "$TZ:-";
      };
    };
  };

  dbus = cfg: {
    expr = lib.filter forbiddenBus (builtins.attrNames cfg.dbus.policies);
    expected = [ ];
  };

  # 網路與 Wayland/PipeWire 是瀏覽器的工作所需;私有 /tmp 讓每個 sandbox
  # 的 instance socket 不會互相看見。
  required = cfg: {
    expr = {
      inherit (cfg.bubblewrap) network;
      inherit (cfg.bubblewrap.sockets) wayland pipewire;
      tmpfs = map render cfg.bubblewrap.tmpfs;
    };
    expected = {
      network = true;
      wayland = true;
      pipewire = true;
      tmpfs = [ "/tmp" ];
    };
  };

  # 瀏覽器只看到過濾後的 FIDO 節點,不是整個 /dev 或 udev 資料庫。
  fido = cfg: {
    expr = {
      dev = lib.filter (path: path == "/dev/fido-hidraw") (paths cfg.bubblewrap.bind.dev);
      ro = lib.filter (
        path:
        lib.elem path [
          "/sys/class/hidraw"
          "/run/udev/data"
          "/run/udev/control"
        ]
      ) (paths cfg.bubblewrap.bind.ro);
    };
    expected = {
      dev = [ "/dev/fido-hidraw" ];
      ro = [
        "/sys/class/hidraw"
        "/run/udev/data"
        "/run/udev/control"
      ];
    };
  };
in
{
  nagram-binds = binds nagram;
  nagram-namespaces = namespaces nagram;
  nagram-session = session nagram;
  nagram-environment = environment nagram;
  nagram-dbus = dbus nagram;
  nagram-required = required nagram;

  firefox-binds = binds firefox;
  firefox-namespaces = namespaces firefox;
  firefox-session = session firefox;
  firefox-environment = environment firefox;
  firefox-dbus = dbus firefox;
  firefox-required = required firefox;
  firefox-fido = fido firefox;

  firefox-app = {
    expr = {
      inherit (firefox.flatpak) appId desktopFile;
    };
    expected = {
      appId = "org.mozilla.firefox";
      desktopFile = "firefox.desktop";
    };
  };

  # profile、快取與 Downloads 是 Firefox 唯一需要寫入的家目錄路徑。
  firefox-profile = {
    expr = {
      rwMissing = lib.filter (path: !(lib.elem path (paths firefox.bubblewrap.bind.rw))) [
        "$XDG_CONFIG_HOME:-$HOME/.config/mozilla"
        "$XDG_CACHE_HOME:-$HOME/.cache/mozilla"
        "$XDG_DOWNLOAD_DIR:-$HOME/Downloads"
      ];
      roMissing = lib.filter (path: !(lib.elem path (paths firefox.bubblewrap.bind.ro))) [
        "$HOME/.config/mimeapps.list"
        "$HOME/.config/user-dirs.dirs"
      ];
    };
    expected = {
      rwMissing = [ ];
      roMissing = [ ];
    };
  };

  chrome-binds = binds chrome;
  chrome-namespaces = namespaces chrome;
  chrome-session = session chrome;
  chrome-environment = environment chrome;
  chrome-dbus = dbus chrome;
  chrome-required = required chrome;
  chrome-fido = fido chrome;

  chrome-app = {
    expr = {
      inherit (chrome.flatpak) appId desktopFile;
    };
    expected = {
      appId = "com.google.Chrome";
      desktopFile = "google-chrome.desktop";
    };
  };

  # Chrome 的 profile、快取、NSS 憑證庫與 Downloads 可寫。
  chrome-profile = {
    expr = {
      rwMissing = lib.filter (path: !(lib.elem path (paths chrome.bubblewrap.bind.rw))) [
        "$XDG_CONFIG_HOME:-$HOME/.config/google-chrome"
        "$XDG_CACHE_HOME:-$HOME/.cache/google-chrome"
        "$HOME/.pki"
        "$HOME/.local/share/pki"
        "$XDG_DOWNLOAD_DIR:-$HOME/Downloads"
      ];
      roMissing = lib.filter (path: !(lib.elem path (paths chrome.bubblewrap.bind.ro))) [
        "$HOME/.config/mimeapps.list"
        "$HOME/.config/user-dirs.dirs"
      ];
    };
    expected = {
      rwMissing = [ ];
      roMissing = [ ];
    };
  };
}
