{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.fcitx5;
  fonts = config.desktop'.fonts;

  # 直接把 default.yaml 與預編譯產物包進 rimeDataPkgs:避免 hm'.xdg.dataFile
  # 與 preservation 掛載競態,也避免 /nix/store 固定 mtime 導致持久化 build/
  # 在日後更新 rime-ice 或方案設定時不會自動重編。
  rimeDefault = pkgs.writeTextDir "share/rime-data/default.yaml" ''
    __include: rime_ice_suggestion:/
    schema_list:
      - schema: rime_ice
  '';

  rimeData = pkgs.symlinkJoin {
    name = "rime-ice-configured";
    paths = [
      pkgs.rime-ice
      rimeDefault
    ];
    postBuild = ''
      rm -rf "$out/share/rime-data/build"
      mkdir -p "$out/share/rime-data/build" "$TMPDIR/rime-user"
      GLOG_logtostderr=1 ${pkgs.librime}/bin/rime_deployer --build \
        "$TMPDIR/rime-user" \
        "$out/share/rime-data" \
        "$out/share/rime-data/build"
    '';
  };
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
          pkgs.fcitx5-mellow-themes
          (pkgs.fcitx5-rime.override {
            rimeDataPkgs = [ rimeData ];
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
          }
          // lib.optionalAttrs fonts.enable {
            Font = "${fonts.ui} ${toString fonts.size}";
            MenuFont = "${fonts.ui} ${toString fonts.size}";
          };
        };
      };
    };

    # 只持久化資料目錄(Rime 詞庫)。Nix 宣告的設定位於
    # /etc/xdg/fcitx5;持久化 .config/fcitx5 會讓 UI 寫回的值長期蓋過宣告。
    preservation'.user.directories = [
      {
        directory = ".local/share/fcitx5";
        mode = "0700";
      }
    ];
  };
}
