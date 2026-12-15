#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26
S=$W/src/xen-qubes-4.19.6-7
B=$W/build/qubes-rel-noxenoprof
mkdir -p $B
sed -e 's/^CONFIG_XENOPROF=y/# CONFIG_XENOPROF is not set/' $W/src/qubes-vmm-xen-r43/config > $B/.config
diff $W/src/qubes-vmm-xen-r43/config $B/.config
cd $S/xen
nice -n 19 make -s O=$B olddefconfig > $W/logs/16-noxenoprof-olddefconfig.log 2>&1; echo "olddefconfig rc=$?"
grep -E 'XENOPROF' $B/.config
nice -n 19 make -j16 O=$B > $W/logs/16-build-noxenoprof.log 2>&1; echo "build rc=$?"
nm $B/xen-syms | grep -c -E ' (do_xenoprof_op|passive_domain_do_rdmsr)$'
sha256sum $B/xen.gz
diff <(grep -E '^(CONFIG|# CONFIG)' $W/build/qubes-rel/.config) <(grep -E '^(CONFIG|# CONFIG)' $B/.config)
