#!/bin/bash
set -u
if [ $# -lt 2 ]; then
    echo "usage: QEMU_FUZZ=<n> $0 <patches dir with series> <qemu tree> [extra patch file]" >&2
    exit 2
fi
pdir=$1
tree=$2
extra=${3:-}
fuzz=${QEMU_FUZZ:-0}

apply_one() {
    local file=$1 name out rc offs fz
    name=$(basename "$file")
    out=$(patch -p1 --fuzz="$fuzz" --no-backup-if-mismatch --batch -i "$file" 2>&1)
    rc=$?
    if [ $rc -ne 0 ]; then
        echo "$name FAIL"
        echo "$out" | sed 's/^/    /'
        return 1
    fi
    fz=$(echo "$out" | grep -c ' with fuzz ')
    offs=$(echo "$out" | grep -c ' offset ')
    if [ "$fz" -gt 0 ]; then
        echo "$name FUZZ($fz)"
    elif [ "$offs" -gt 0 ]; then
        echo "$name OFFSET($offs)"
    else
        echo "$name OK"
    fi
}

cd "$tree" || exit 2
while read -r f; do
    [ -z "$f" ] && continue
    case "$f" in \#*) continue ;; esac
    apply_one "$pdir/$f" || exit 1
done < "$pdir/series"
if [ -n "$extra" ]; then
    apply_one "$extra" || exit 1
fi
exit 0
