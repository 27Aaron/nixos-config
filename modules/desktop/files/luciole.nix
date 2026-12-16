{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.luciole;

  # 上游將 org.freedesktop.FileManager1 服務檔命名為 dev.noctalia.luciole.FileManager1.service,
  # dbus-broker 要求檔名與 D-Bus 名稱一致;見 WA-031。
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

    # GVfs 提供回收桶、卸除式裝置與遠端位置;user-dirs 的掛載點已帶 x-gvfs-trash。
    services.gvfs.enable = true;

    # 不持久化 ~/.local/share/Trash:回收桶須與檔案同檔案系統,bind 至持久卷會導致
    # 家目錄頂層檔案無法刪除。持久目錄內的刪除檔進各自的 .Trash-$uid,由 desktop'.trash 定期清理。
    preservation'.user.directories = [
      # Luciole 書籤共用 ~/.config/gtk-3.0/bookmarks 並以原子替換寫入,
      # 無法單檔 bind mount,持久化整個目錄。
      {
        directory = ".config/gtk-3.0";
        mode = "0700";
      }
      {
        directory = ".config/luciole";
        mode = "0700";
      }
      {
        directory = ".local/state/luciole";
        mode = "0700";
      }

      # 執行期中繼資料,無法由設定重建。
      {
        directory = ".local/share/gvfs-metadata";
        mode = "0700";
      }

      # 縮圖可能洩漏私人檔案,設 0700;保留可免去重新產生。
      {
        directory = ".cache/thumbnails";
        mode = "0700";
      }
    ];
  };
}
