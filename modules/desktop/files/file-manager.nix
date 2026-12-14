{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.desktop'.file-manager;
in
{
  options.desktop'.file-manager = {
    enable = lib.mkEnableOption "Nautilus file manager with GVfs trash support";
  };

  config = lib.mkIf cfg.enable {
    desktop'.dconf.enable = lib.mkDefault true;

    # programs.niri 僅註冊 D-Bus 服務;裝進系統才能將 .desktop 放入 XDG_DATA_DIRS 供 mime-apps 與 portal 使用。
    environment.systemPackages = [
      pkgs.nautilus

      # 提供 gio(終端機移至回收桶)。
      pkgs.glib.bin
    ];

    # GVfs 提供回收桶(trash:///)與卸除式裝置;user-dirs 的掛載點已帶 x-gvfs-trash。
    services.gvfs.enable = true;

    # 不持久化 ~/.local/share/Trash:回收桶須與檔案同檔案系統,bind 至持久卷會導致
    # 家目錄頂層檔案無法刪除。持久目錄內的刪除檔進各自的 .Trash-$uid,由 desktop'.trash 定期清理。
    preservation'.user.directories = [
      # 執行期中繼資料,無法由設定重建。
      {
        directory = ".local/share/gvfs-metadata";
        mode = "0700";
      }
      {
        directory = ".local/share/nautilus";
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
