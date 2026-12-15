#!/bin/bash
# pkg.sh set <dir>    : install every RPM in <dir> whose package name is installed in dom0 (up- or downgrade)
# optional 3rd arg: regex of package names to restrict to
# pkg.sh check <dir>  : show whether installed packages are exactly the RPMs in <dir> (SHA256 header)
set -u
B=/root/e2e/REV193MA2
mode=$1; dir=$2; [ -d "$dir" ] || dir=$B/$2; [ -d "$dir" ] || dir=$B/rpms/$2
list=()
for f in "$dir"/*.rpm; do
  n=$(rpm -qp --qf '%{NAME}' "$f" 2>/dev/null)
  [ -n "${3:-}" ] && ! [[ $n =~ ${3} ]] && continue
  rpm -q "$n" >/dev/null 2>&1 && list+=("$f")
done
case $mode in
 set) echo "$(date -u +%FT%TZ) REV-193-MARMAREK-A2 swap: $(basename $dir) -> $(for f in "${list[@]}"; do rpm -qp --qf '%{NAME} ' $f; done)(logs $B/logs, boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
     rpm -Uvh --oldpackage --replacepkgs "${list[@]}" 2>&1 | grep -vE '^\s*$' ;;
 check) for f in "${list[@]}"; do n=$(rpm -qp --qf '%{NAME}' "$f"); a=$(rpm -qp --qf '%{SHA256HEADER}' "$f"); b=$(rpm -q --qf '%{SHA256HEADER}' "$n"); [ "$a" = "$b" ] && echo "OK   $(rpm -q $n)" || echo "DIFF $(rpm -q $n) vs $(basename $f)"; done ;;
esac
