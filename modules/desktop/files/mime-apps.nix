{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.mime-apps;
  d = config.desktop';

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
    hm'.xdg.mimeApps = {
      enable = true;

      defaultApplications =
        lib.optionalAttrs (browser != [ ]) (
          lib.genAttrs [
            "text/html"
            "text/xml"
            "application/xml"
            "application/xhtml+xml"
            "application/xhtml_xml"
            "application/rdf+xml"
            "application/rss+xml"
            "application/pdf"
            "application/x-extension-htm"
            "application/x-extension-html"
            "application/x-extension-shtml"
            "application/x-extension-xht"
            "application/x-extension-xhtml"
            "x-scheme-handler/about"
            "x-scheme-handler/ftp"
            "x-scheme-handler/http"
            "x-scheme-handler/https"
          ] (_: browser)
        )
        // lib.optionalAttrs (editor != [ ]) (
          lib.genAttrs [
            "text/plain"
            "application/json"
          ] (_: editor)
        )
        // lib.optionalAttrs d.vscode.enable {
          "x-scheme-handler/vscode" = [ "code-url-handler.desktop" ];
        }
        // lib.optionalAttrs d.telegram.enable (
          lib.genAttrs [
            "x-scheme-handler/tg"
            "x-scheme-handler/tonsite"
            "x-scheme-handler/ton"
          ] (_: [ "org.telegram.desktop.desktop" ])
        )
        // lib.optionalAttrs d.inir.enable {
          "inode/directory" = [
            "inir-files.desktop"
            "org.gnome.Nautilus.desktop"
          ];
        }
        // lib.optionalAttrs d.magpie.enable {
          "x-scheme-handler/magpie" = [ "magpie.desktop" ];
        }
        // lib.optionalAttrs d.media.enable (
          lib.genAttrs [
            "image/avif"
            "image/bmp"
            "image/gif"
            "image/jpeg"
            "image/jxl"
            "image/png"
            "image/svg+xml"
            "image/tiff"
            "image/webp"
          ] (_: [ "org.gnome.Loupe.desktop" ])
          // lib.genAttrs [
            "video/mp4"
            "video/mpeg"
            "video/ogg"
            "video/quicktime"
            "video/webm"
            "video/x-matroska"
            "video/x-msvideo"
          ] (_: [ "mpv.desktop" ])
        );
    };

    hm'.home.packages = [ pkgs.xdg-utils ];
  };
}
