#!/bin/bash
W=/srv/exp-u24; L=$W/logs/repo-facts.log
{
echo
echo "######## appended $(date -u +%FT%TZ)"
cd $W/qubes-vmm-xen
echo "== qubes-vmm-xen: full patch list of v4.19.6-7 (spec order)"; git show v4.19.6-7:xen.spec.in | sed -n 's/^Patch[0-9]*:[[:space:]]*//p'
echo "== qubes-vmm-xen: package history v4.19.4-9..v4.19.6-7"; git log --format='%h %cs %d %s' v4.19.4-9..v4.19.6-7 | cat
cd $W/qubes-linux-kernel
echo "== kernel XSA patches vs xenbits (git patch-id --stable)"
for t in v6.18.66-2 v6.12.120-2 v7.3.7-2-latest; do for f in xsa544-linux-1.patch xsa544-linux-2.patch xsa546-linux.patch; do a=$(git show $t:$f | git patch-id --stable | cut -d' ' -f1); b=$(git patch-id --stable < $W/xsa/files/$f | cut -d' ' -f1); echo "$t $f qubes=$a xenbits=$b $([ "$a" = "$b" ] && echo IDENTICAL || echo DIFFERENT)"; done; done
echo "== kernel mitigation config (v6.18.66-2 config-base, config-qubes)"
git grep -n "CPU_MITIGATIONS\|CONFIG_MITIGATION_" v6.18.66-2 -- config-base config-qubes
echo "count on: $(git grep -c '^CONFIG_MITIGATION_.*=y' v6.18.66-2 -- config-base | cut -d: -f3)  count off: $(git grep -c 'CONFIG_MITIGATION_.* is not set' v6.18.66-2 -- config-base config-qubes | cut -d: -f3 | paste -sd+ | bc 2>/dev/null)"
cd $W/qubes-vmm-xen-stubdom-linux
echo "== stubdom kernel build config (Makefile.stubdom)"; git show v4.3.4:Makefile.stubdom | sed -n '303,309p'; git show v4.3.4:Makefile.stubdom | grep -n "KERNEL_CONFIG" | head -5
for f in 05-base 10-xen 20-qemu; do echo "linux/config/$f: $(git show v4.3.4:linux/config/$f | grep -c .) lines"; done
git ls-tree --name-only v4.3.4 linux/config/
echo "== end append"
} >> $L 2>&1
tail -n 62 $L | cut -c1-200
