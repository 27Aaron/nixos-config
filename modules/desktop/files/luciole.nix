{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.luciole;

  # 上游将 org.freedesktop.FileManager1 服务文件命名为 dev.noctalia.luciole.FileManager1.service，
  # dbus-broker 要求文件名与 D-Bus 名称一致，见 WA-033。
  luciole =
    pkgs.runCommand "luciole-${pkgs.luciole.version}"
      {
        inherit (pkgs.luciole) meta;
      }
      ''
        mkdir -p "$out"
        ${lib.getExe pkgs.lndir} -silent "${pkgs.luciole}" "$out"
        mv "$out/share/dbus-1/services/dev.noctalia.luciole.FileManager1.service" \
          "$out/share/dbus-1/services/org.freedesktop.FileManager1.service"
      '';
in
{
  options.desktop'.luciole = {
    enable = lib.mkEnableOption "Luciole Wayland file manager with GVfs trash support";
  };

  config = lib.mkIf cfg.enable {
    desktop'.dconf.enable = lib.mkDefault true;

    environment.systemPackages = [ luciole ];
    xdg.portal.extraPortals = lib.mkIf config.xdg.portal.enable [ luciole ];

    # Niri 上游模块默认用 Nautilus 提供 FileChooser，关闭后改指向 gtk（无 mkDefault）；
    # 启用 Luciole 时禁用 Nautilus 并强制将其设为 Niri 的 FileChooser 后端。
    programs.niri.useNautilus = false;
    xdg.portal.config.niri."org.freedesktop.impl.portal.FileChooser" =
      lib.mkIf config.programs.niri.enable
        (
          lib.mkForce [
            "luciole"
            "gtk"
          ]
        );

    # GVfs 提供回收站、可移动设备与远程位置支持。
    services.gvfs.enable = true;

    # 不持久化 ~/.local/share/Trash：回收站须与文件同文件系统，bind 到持久卷会导致家目录顶层文件无法删除。
    preservation'.user.directories = [
      # Luciole 书签共用 ~/.config/gtk-3.0/bookmarks 并原子替换写入，无法单文件 bind mount。
      ".config/gtk-3.0"
      ".config/luciole"
      ".local/state/luciole"
      # 运行时元数据，无法从配置重建。
      ".local/share/gvfs-metadata"
      # 缩略图可能泄露私人文件；保留可免去重新生成。
      ".cache/thumbnails"
    ];
  };
}
