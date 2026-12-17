{
  config,
  inputs,
  lib,
  vars,
  ...
}:
let
  cfg = config.desktop'.inir;
  cursor = config.desktop'.cursor;
in
{
  imports = [ inputs.inir.nixosModules.default ];

  options.desktop'.inir = {
    enable = lib.mkEnableOption "the iNiR desktop shell for Niri";

    displayManager = lib.mkOption {
      type = lib.types.enum [
        "sddm"
        "greetd"
        "none"
      ];
      default = "sddm";
      description = "Login manager configured by iNiR (sddm uses the ii-pixel theme).";
    };

    loginBackground = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Static background image for the SDDM ii-pixel login screen.";
    };

    webEngine = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable Qt WebEngine for the Web Apps tab of Material's sidebar.";
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      programs.inir = {
        enable = true;
        users = [ vars.username ];
        inherit (cfg) webEngine;

        desktop = {
          enable = true;
          inherit (cfg) displayManager loginBackground;
        };
      };

      services.displayManager.sddm.settings.Theme =
        lib.mkIf (cfg.displayManager == "sddm" && cursor.enable)
          {
            CursorTheme = cursor.name;
            CursorSize = cursor.size;
          };

      # GVfs 提供回收桶、卸除式裝置與遠端位置,供 iNiR Files 與 Nautilus 使用。
      services.gvfs.enable = true;

      # iNiR 內部仍透過 ~/.config/illogical-impulse 讀取設定,tmpfs 重開機後確保符號連結指向持久化的 .config/inir。
      systemd.user.tmpfiles.rules = [
        "L %h/.config/illogical-impulse - - - - %h/.config/inir"
      ];
    })

    # 依最終狀態判斷;保留 iNiR 設定、Quickshell 本機副本、Hub 套件(含 Material 家族)、生成配色與工作階段狀態。
    (lib.mkIf config.programs.inir.enable {
      preservation'.user.directories = [
        {
          directory = ".config/inir";
          mode = "0700";
        }
        {
          directory = ".config/quickshell";
          mode = "0700";
        }
        {
          directory = ".config/matugen";
          mode = "0700";
        }
        {
          directory = ".config/gtk-3.0";
          mode = "0700";
        }
        {
          directory = ".config/gtk-4.0";
          mode = "0700";
        }
        {
          directory = ".local/share/inir";
          mode = "0700";
        }
        {
          directory = ".local/state/quickshell";
          mode = "0700";
        }
        {
          directory = ".local/share/gvfs-metadata";
          mode = "0700";
        }
        {
          directory = ".cache/thumbnails";
          mode = "0700";
        }
      ];
    })
  ];
}
