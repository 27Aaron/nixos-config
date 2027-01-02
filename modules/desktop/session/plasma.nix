{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.plasma;
  fonts = config.desktop'.fonts;
  tpm2Enabled = config.hardware'.disko.luks.tpm2.enable;

  # KConfigIniBackend 通过 QSaveFile 原子写入（临时文件 + rename）：单文件 bind mount 会触发 EBUSY。
  # 改用 symlink 并预建空目标文件，让 KConfig::setFilePath() 解析 canonicalFilePath 直接在持久卷原子替换，
  # 同时保证首次启动时悬空 symlink 不会被覆盖成 tmpfs 普通文件。
  kconfigFiles =
    map
      (file: {
        inherit file;
        how = "symlink";
        createLinkTarget = true;
      })
      [
        ".config/arkrc"
        ".config/baloofilerc"
        ".config/dolphinrc"
        ".config/gwenviewrc"
        ".config/katerc"
        ".config/kcminputrc"
        ".config/kdeglobals"
        ".config/kglobalshortcutsrc"
        ".config/khotkeysrc"
        ".config/konsolerc"
        ".config/kscreenlockerrc"
        ".config/ksmserverrc"
        ".config/ksplashrc"
        ".config/kwalletrc"
        ".config/kwinrc"
        ".config/kwinrulesrc"
        ".config/kxkbrc"
        ".config/okularrc"
        ".config/plasma-localerc"
        ".config/plasma-org.kde.plasma.desktop-appletsrc"
        ".config/plasmanotifyrc"
        ".config/plasmarc"
        ".config/plasmashellrc"
        ".config/powerdevilrc"
        ".config/powermanagementprofilesrc"
        ".config/spectaclerc"
        ".config/systemsettingsrc"
        ".local/state/dolphinstaterc"
      ];
in
{
  options.desktop'.plasma = {
    enable = lib.mkEnableOption "the KDE Plasma 6 desktop environment";
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = !config.services.gnome.gnome-keyring.enable;
          message = "desktop'.plasma uses KWallet for org.freedesktop.secrets; disable desktop'.gnome-keyring to avoid D-Bus conflicts.";
        }
      ];

      services.desktopManager.plasma6.enable = true;

      # 精简不需要的重型套件与外围组件，保留 Dolphin、Konsole、Kate、Okular、Gwenview、Spectacle 与 Ark。
      programs.kde-pim.enable = false;
      services.orca.enable = false;

      environment = {
        plasma6.excludePackages = with pkgs.kdePackages; [
          elisa
          khelpcenter
          krdp
          plasma-keyboard
          qrca
          qtvirtualkeyboard
        ];

        # 让 Electron 与 Chromium 应用在 Plasma Wayland 下默认走原生 Wayland。
        sessionVariables.NIXOS_OZONE_WL = "1";

        # 通过 /etc/xdg 写入系统默认值，用户后续在系统设置中的修改写入 ~/.config 叠加生效。
        etc = {
          # TPM2 无 PIN 主机用 Kiosk 不可变标记锁定唤醒锁屏（见 WA-032）。
          "xdg/kscreenlockerrc".text = ''
            [Daemon]
            ${if tpm2Enabled then "LockOnResume[$i]=true" else "LockOnResume=true"}
          '';
        }
        // lib.optionalAttrs config.desktop'.fcitx5.enable {
          # 指向当前世代稳定路径，避免写入 /nix/store 哈希在升级后失效。
          "xdg/kwinrc".text = ''
            [Wayland]
            InputMethod[$e]=/run/current-system/sw/share/applications/org.fcitx.Fcitx5.desktop
          '';
        }
        // lib.optionalAttrs fonts.enable {
          "xdg/kdeglobals".text = ''
            [General]
            fixed=${fonts.mono},10,-1,5,400,0,0,0,0,0
            font=${fonts.ui},10,-1,5,400,0,0,0,0,0
            menuFont=${fonts.ui},10,-1,5,400,0,0,0,0,0
            smallestReadableFont=${fonts.ui},8,-1,5,400,0,0,0,0,0
            toolBarFont=${fonts.ui},10,-1,5,400,0,0,0,0,0

            [WM]
            activeFont=${fonts.ui},10,-1,5,400,0,0,0,0,0
          '';
        };
      };
    })

    # 按最终状态判断，确保其他方式启用 Plasma 6 时同样持久化关键状态。
    (lib.mkIf config.services.desktopManager.plasma6.enable {
      # AccountsService 存放用户头像（icons/ 0775 供登录器读取）与账户元数据（users/ 0700）。
      preservation'.os.directories = [
        {
          directory = "/var/lib/AccountsService";
          mode = "0755";
        }
      ];

      systemd.services.accounts-daemon.unitConfig.RequiresMountsFor = [
        "/var/lib/AccountsService"
      ];

      preservation'.user = {
        directories = [
          ".config/KDE"
          ".config/gtk-4.0"
          ".config/kde.org"
          ".config/kdedefaults"
          ".config/plasma-workspace"
          ".config/xsettingsd"
          ".local/share/RecentDocuments"
          ".local/share/baloo"
          ".local/share/color-schemes"
          ".local/share/dolphin"
          ".local/share/kactivitymanagerd"
          ".local/share/kate"
          ".local/share/klipper"
          ".local/share/konsole"
          ".local/share/kscreen"
          ".local/share/kwalletd"
          ".local/share/kxmlgui5"
          ".local/share/okular"
          ".local/share/plasma"
          ".local/share/wallpapers"
        ]
        ++ lib.optionals (!config.desktop'.luciole.enable) [
          ".config/gtk-3.0"
          ".cache/thumbnails"
        ];

        files = kconfigFiles ++ [
          {
            # KBookmarkManager 使用 QSaveFile 写入，不预建空文件避免首次解析空 XML 报错；
            # Qt6 QSaveFile::open() 会解析悬空 symlink 并在持久卷同目录原子提交。
            file = ".local/share/user-places.xbel";
            how = "symlink";
          }
        ];
      };
    })
  ];
}
