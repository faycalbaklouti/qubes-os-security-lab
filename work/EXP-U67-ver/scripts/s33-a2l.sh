#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
S=$V/shipped/debug/xen-syms-4.19.6
echo "== addr2line on the shipped xen-syms-4.19.6 (build of xen-hypervisor-4.19.6-9.fc41)"
for a in ffff82d040301dc0 ffff82d040302050 ffff82d040225968 ffff82d0402ee633; do echo "$a: $(addr2line -f -i -e $S 0x$a | tr '\n' ' ')"; done
