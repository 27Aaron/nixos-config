{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.fcitx5;
  theme = config.desktop'.theme;

  mellow-themes = "${pkgs.fcitx5-mellow-themes}/share/fcitx5/themes";
in
{
  options.desktop'.fcitx5 = {
    enable = lib.mkEnableOption "Fcitx5 input method with Rime";
  };

  config = lib.mkIf cfg.enable {
    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";

      fcitx5 = {
        waylandFrontend = true;
        addons = [
          pkgs.fcitx5-gtk
          pkgs.qt6Packages.fcitx5-qt
          (pkgs.fcitx5-rime.override {
            rimeDataPkgs = [ pkgs.rime-ice ];
          })
        ];

        settings = {
          inputMethod = {
            "Groups/0" = {
              Name = "Default";
              "Default Layout" = "us";
              DefaultIM = "rime";
            };
            "Groups/0/Items/0" = {
              Name = "keyboard-us";
              Layout = "";
            };
            "Groups/0/Items/1" = {
              Name = "rime";
              Layout = "";
            };
            GroupOrder = {
              "0" = "Default";
            };
          };

          addons.classicui.globalSection = {
            Theme = "mellow-wechat";
            DarkTheme = "mellow-wechat-dark";
            UseDarkTheme = true;
            Font = "${theme.fonts.ui} ${toString theme.fonts.size}";
            MenuFont = "${theme.fonts.ui} ${toString theme.fonts.size}";
          };
        };
      };
    };

    # 僅連結主題目錄,維持資料目錄可寫以保存詞庫。
    hm'.xdg.dataFile = {
      "fcitx5/themes/mellow-wechat".source = "${mellow-themes}/mellow-wechat";
      "fcitx5/themes/mellow-wechat-dark".source = "${mellow-themes}/mellow-wechat-dark";
    };

    hm'.xdg.dataFile."fcitx5/rime/default.custom.yaml".text = ''
      patch:
        __include: rime_ice_suggestion:/
        schema_list:
          - schema: rime_ice
    '';

    # 只持久化資料目錄(Rime 詞庫、主題連結)。Nix 宣告的設定位於
    # /etc/xdg/fcitx5;持久化 .config/fcitx5 會讓 UI 寫回的值長期蓋過宣告。
    preservation'.user.directories = [
      {
        directory = ".local/share/fcitx5";
        mode = "0700";
      }
    ];
  };
}
