{ pkgs, fidoDir }:

# 讓沙箱瀏覽器看到 FIDO hidraw 節點的替代 bwrap。
#
# 瀏覽器從 /sys/class/hidraw 找到金鑰,再開 /dev/hidrawN;沙箱的 /dev 是
# 私有 tmpfs,沒有這些節點。主機在插拔時把 FIDO 節點硬連結到
# /dev/fido-hidraw,沙箱綁定這個目錄;這個腳本在 bwrap 的 "--" 前插入
# /dev/hidraw0..63 的 symlink,讓熱插拔也能用。
pkgs.writeShellScriptBin "bwrap" ''
  set -eu

  args=()
  injected=0
  # nixpak 的啟動器在 "--" 前放完 sandbox 選項;D-Bus proxy 的 bwrap
  # 沒有 "--",保持不變。
  for arg in "$@"; do
    if [ "$injected" -eq 0 ] && [ "$arg" = "--" ]; then
      for ((n = 0; n < 64; n++)); do
        args+=(--symlink "${fidoDir}/hidraw$n" "/dev/hidraw$n")
      done
      injected=1
    fi
    args+=("$arg")
  done

  exec "${pkgs.bubblewrap}/bin/bwrap" "''${args[@]+"''${args[@]}"}"
''
