{
  config,
  lib,
  ...
}:
let
  cfg = config.desktop'.user-dirs;
  dirs = {
    desktop = "Desktop";
    documents = "Documents";
    download = "Downloads";
    music = "Music";
    pictures = "Pictures";
    videos = "Videos";
  };
in
{
  options.desktop'.user-dirs.enable = lib.mkEnableOption "XDG user directories";

  config = lib.mkIf cfg.enable {
    hm'.xdg = {
      userDirs = {
        enable = true;
        createDirectories = true;
        projects = null;
        publicShare = null;
        templates = null;
      }
      // lib.mapAttrs (_: dir: "$HOME/${dir}") dirs;
      configFile."user-dirs.locale".text = "en_US";
    };

    # x-gvfs-trash 让文件管理器为这些挂载点启用回收站。
    preservation'.user.directories = map (directory: {
      inherit directory;
      mountOptions = [ "x-gvfs-trash" ];
    }) (lib.attrValues dirs);
  };
}
