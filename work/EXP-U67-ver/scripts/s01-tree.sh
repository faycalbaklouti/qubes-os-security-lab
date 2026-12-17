#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
exec > >(tee $V/logs/01-qubes-tree.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
Q=$V/src/qubes-vmm-xen.git
rm -rf $V/src/vmm-r43 && mkdir -p $V/src/vmm-r43 && git -C $Q archive release4.3 | tar -x -C $V/src/vmm-r43
ls $V/src/vmm-r43 | head -50
echo "--- series"
ls $V/src/vmm-r43/series*.conf 2>/dev/null; wc -l $V/src/vmm-r43/series*.conf 2>/dev/null
grep -n -i -E "^Patch|%autopatch|%autosetup|series" $V/src/vmm-r43/xen.spec.in | head -20
