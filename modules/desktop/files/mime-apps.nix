{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.mime-apps;
  d = config.desktop';
in
{
  options.desktop'.mime-apps = {
    enable = lib.mkEnableOption "default applications for MIME types";
  };

  config = lib.mkIf cfg.enable {
    # 僅綁定主機已啟用的程式,避免懸空 desktop 項目。
    hm'.xdg.mimeApps = {
      enable = true;

      defaultApplications = lib.optionalAttrs d.luciole.enable {
        "inode/directory" = [ "dev.noctalia.luciole.desktop" ];
      };
    };

    hm'.home.packages = [ pkgs.xdg-utils ];
  };
}
