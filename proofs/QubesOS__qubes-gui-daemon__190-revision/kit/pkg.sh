#!/bin/bash
# pkg.sh set|check <dir> [name-regex]: install, or compare by header hash, the RPMs in <dir> whose package is installed in dom0
set -u
mode=$1; dir=$2
list=()
for f in "$dir"/*.rpm; do
  n=$(rpm -qp --qf '%{NAME}' "$f" 2>/dev/null)
  [ -n "${3:-}" ] && ! [[ $n =~ ${3} ]] && continue
  rpm -q "$n" >/dev/null 2>&1 && list+=("$f")
done
case $mode in
 set) echo "$(date -u +%FT%TZ) RESUBMIT-V3-gui-daemon SWAP $(basename "$dir") -> $(for f in "${list[@]}"; do rpm -qp --qf '%{NAME} ' "$f"; done)" >> /root/e2e/SWAP.log
      rpm -Uvh --oldpackage --replacepkgs "${list[@]}" 2>&1 | grep -vE '^\s*$' ;;
 check) for f in "${list[@]}"; do n=$(rpm -qp --qf '%{NAME}' "$f"); a=$(rpm -qp --qf '%{SHA256HEADER}' "$f"); b=$(rpm -q --qf '%{SHA256HEADER}' "$n"); [ "$a" = "$b" ] && echo "OK   $(rpm -q "$n")" || echo "DIFF $(rpm -q "$n") vs $(basename "$f")"; done ;;
esac
