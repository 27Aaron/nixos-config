{ lib, pkgs }:
pkgs.writeShellScript "wait-for-address" ''
  set -eu
  addr=$1
  case $addr in
    \[*\])
      addr=''${addr#\[}
      addr=''${addr%\]}
      ;;
  esac
  case $addr in
    *:*) prefix=128 ;;
    *) prefix=32 ;;
  esac
  i=0
  while [ "$i" -lt 60 ]; do
    # 排除 IPv6 DAD 尚未完成的 tentative 位址,否則 bind() 仍會報 EADDRNOTAVAIL。
    if [ -n "$(${lib.getExe' pkgs.iproute2 "ip"} -o addr show to "$addr/$prefix" -tentative 2>/dev/null)" ]; then
      exit 0
    fi
    i=$((i + 1))
    ${lib.getExe' pkgs.coreutils "sleep"} 1
  done
  echo "wait-for-address: $addr was not assigned within 60s" >&2
  exit 1
''
