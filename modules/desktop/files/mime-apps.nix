{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.mime-apps;
  d = config.desktop';

  # 偏好程式排最前,其餘已啟用的程式保留為 fallback。
  ordered =
    preferred: candidates:
    let
      partitions = lib.partition (c: c.name == preferred) (lib.filter (c: c.enabled) candidates);
    in
    map (c: c.desktop) (partitions.right ++ partitions.wrong);

  browser = ordered cfg.preferredBrowser [
    {
      name = "chrome";
      enabled = d.chrome.enable;
      desktop = "google-chrome.desktop";
    }
    {
      name = "firefox";
      enabled = d.firefox.enable;
      desktop = "firefox.desktop";
    }
  ];

  editor = ordered cfg.preferredEditor [
    {
      name = "zed";
      enabled = d.zed.enable;
      desktop = "dev.zed.Zed.desktop";
    }
    {
      name = "vscode";
      enabled = d.vscode.enable;
      desktop = "code.desktop";
    }
  ];
in
{
  options.desktop'.mime-apps = {
    enable = lib.mkEnableOption "default applications for MIME types";

    preferredBrowser = lib.mkOption {
      type = lib.types.enum [
        "chrome"
        "firefox"
      ];
      default = "chrome";
      description = "Preferred browser for web and PDF MIME types; the other enabled browser remains as fallback.";
    };

    preferredEditor = lib.mkOption {
      type = lib.types.enum [
        "zed"
        "vscode"
      ];
      default = "zed";
      description = "Preferred editor for text and JSON MIME types; the other enabled editor remains as fallback.";
    };
  };

  config = lib.mkIf cfg.enable {
    # 僅綁定主機已啟用的程式,避免懸空 desktop 項目。
    hm'.xdg.mimeApps = {
      enable = true;

      defaultApplications =
        lib.optionalAttrs (browser != [ ]) {
          "text/html" = browser;
          "text/xml" = browser;
          "application/xml" = browser;
          "application/xhtml+xml" = browser;
          "application/xhtml_xml" = browser;
          "application/rdf+xml" = browser;
          "application/rss+xml" = browser;
          "application/pdf" = browser;
          "application/x-extension-htm" = browser;
          "application/x-extension-html" = browser;
          "application/x-extension-shtml" = browser;
          "application/x-extension-xht" = browser;
          "application/x-extension-xhtml" = browser;
          "x-scheme-handler/about" = browser;
          "x-scheme-handler/ftp" = browser;
          "x-scheme-handler/http" = browser;
          "x-scheme-handler/https" = browser;
        }
        // lib.optionalAttrs (editor != [ ]) {
          "text/plain" = editor;
          "application/json" = editor;
        }
        // lib.optionalAttrs d.vscode.enable {
          "x-scheme-handler/vscode" = [ "code-url-handler.desktop" ];
        }
        // lib.optionalAttrs d.claude-desktop.enable {
          "x-scheme-handler/claude" = [ "com.anthropic.Claude.desktop" ];
        }
        // lib.optionalAttrs d.dsh-desktop.enable {
          "x-scheme-handler/dsh" = [ "deepseek-ai-dsh-desktop.desktop" ];
        }
        // lib.optionalAttrs d.telegram.enable {
          "x-scheme-handler/tg" = [ "org.telegram.desktop.desktop" ];
          "x-scheme-handler/tonsite" = [ "org.telegram.desktop.desktop" ];
          "x-scheme-handler/ton" = [ "org.telegram.desktop.desktop" ];
        }
        // lib.optionalAttrs d.file-manager.enable {
          "inode/directory" = [ "org.gnome.Nautilus.desktop" ];
        };
    };

    hm'.home.packages = [ pkgs.xdg-utils ];
  };
}
