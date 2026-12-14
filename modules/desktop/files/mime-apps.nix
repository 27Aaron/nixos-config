{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.mime-apps;
  d = config.desktop';

  browser =
    lib.optional d.chrome.enable "google-chrome.desktop"
    ++ lib.optional d.firefox.enable "firefox.desktop";
  editor =
    lib.optional d.zed.enable "dev.zed.Zed.desktop" ++ lib.optional d.vscode.enable "code.desktop";
in
{
  options.desktop'.mime-apps.enable = lib.mkEnableOption "default applications for MIME types";

  config = lib.mkIf cfg.enable {
    # 只綁定主機實際啟用的程式,避免出現懸空的 desktop 項目。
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
        // lib.optionalAttrs d.nagram.enable {
          "x-scheme-handler/tg" = [ "xyz.nextalone.nagram.desktop.desktop" ];
        }
        // lib.optionalAttrs d.file-manager.enable {
          "inode/directory" = [ "org.gnome.Nautilus.desktop" ];
        };
    };

    hm'.home.packages = [ pkgs.xdg-utils ];
  };
}
