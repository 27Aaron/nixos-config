{ pkgs, fidoDir }:

# 讓沙箱瀏覽器看到 FIDO hidraw 節點的替代 bwrap。
#
# 瀏覽器從 /sys/class/hidraw 找到金鑰,再開 /dev/hidrawN;沙箱的 /dev 是
# 私有 tmpfs,沒有這些節點。主機在插拔時把 FIDO 節點硬連結到
# /dev/fido-hidraw,沙箱綁定這個目錄;這個腳本在 bwrap 的 "--" 前插入
# /dev/hidraw0..63 的 symlink,讓熱插拔也能用。
pkgs.writers.writePython3Bin "bwrap"
  {
    flakeIgnore = [ "E501" ];
  }
  ''
    import os
    import sys

    REAL_BWRAP = "${pkgs.bubblewrap}/bin/bwrap"
    FIDO_DIR = "${fidoDir}"
    HIDRAW_COUNT = 64

    args = sys.argv[1:]

    # nixpak 的啟動器在 "--" 前放完 sandbox 選項;D-Bus proxy 的 bwrap
    # 沒有 "--",保持不變。
    if "--" in args:
        symlinks = []
        for n in range(HIDRAW_COUNT):
            symlinks += ["--symlink", f"{FIDO_DIR}/hidraw{n}", f"/dev/hidraw{n}"]
        separator = args.index("--")
        args[separator:separator] = symlinks

    os.execv(REAL_BWRAP, [REAL_BWRAP, *args])
  ''
