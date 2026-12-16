{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.umbriel;
in
{
  options.desktop'.umbriel = {
    enable = lib.mkEnableOption "the Umbriel Wayland compositor";
  };

  config = lib.mkIf cfg.enable {
    programs.umbriel.enable = true;

    # Umbriel 關閉 XWayland;讓未沙箱的 Electron 程式與瀏覽器預設走原生 Wayland。
    environment.sessionVariables.NIXOS_OZONE_WL = "1";

    # /etc/xdg/xdg-desktop-portal/umbriel-portals.conf 會整份遮蔽上游預設檔且不合併;
    # 其他模組寫入 Secret 等後端時,須保留上游的 default 與 FileChooser 設定。
    xdg.portal.config.umbriel = {
      default = lib.mkDefault [
        "umbriel"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = lib.mkDefault [
        "luciole"
        "gtk"
      ];
    };

    # 預先啟動 document portal,確保沙箱啟動前 FUSE 掛載點 $XDG_RUNTIME_DIR/doc 已就緒,
    # 讓各沙箱可直接綁定 doc/by-app/<appId> 而不發生掛載競態。
    systemd.user.services.xdg-document-portal = {
      overrideStrategy = "asDropin";
      wantedBy = [ "graphical-session.target" ];
    };

    # 設定由使用者直接編輯,不由 Nix 生成。
    preservation'.user.directories = [
      ".config/umbriel"
    ];
  };
}
