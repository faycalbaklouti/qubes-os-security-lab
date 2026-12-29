#!/bin/bash
# Apply every PatchNNNN listed in a Qubes xen.spec.in to a Xen source tree, in
# the numeric order RPM's %autosetup uses, with zero fuzz.
#
# usage: apply_spec_patches.sh <qubes-vmm-xen checkout> <xen tree> [<stop before patch number>]
#
# Prints one line per patch: "<number> <file> OK|OFFSET(n)|FAIL" and exits
# non-zero on the first patch that does not apply with --fuzz=0.
set -u
pdir=$1
tree=$2
stop=${3:-99999}

cd "$tree" || exit 2
rc_all=0
while read -r n f; do
    if [ "$((10#$n))" -ge "$stop" ]; then
        break
    fi
    out=$(patch -p1 --fuzz=0 --no-backup-if-mismatch --batch -i "$pdir/$f" 2>&1)
    rc=$?
    if [ $rc -ne 0 ]; then
        echo "$n $f FAIL"
        echo "$out" | sed 's/^/    /'
        rc_all=1
        break
    fi
    offs=$(echo "$out" | grep -c 'offset')
    if [ "$offs" -gt 0 ]; then
        echo "$n $f OFFSET($offs)"
    else
        echo "$n $f OK"
    fi
done < <(grep -E '^Patch[0-9]+:' "$pdir/xen.spec.in" |
         sed -E 's/^Patch([0-9]+):[[:space:]]*([^[:space:]]+).*$/\1 \2/' |
         sort -n)
exit $rc_all
