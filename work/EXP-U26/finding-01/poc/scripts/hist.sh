#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26
cd $W/src/xen-staging
echo "start $(date -u +%FT%TZ)"
git fetch -q --shallow-since=2024-05-01 origin staging 2>&1 | tail -3
echo "fetched $(date -u +%FT%TZ) count=$(git rev-list --count HEAD)"
SCOPE="xen/arch/x86/pv xen/arch/x86/mm.c xen/arch/x86/physdev.c xen/common/xenoprof.c xen/common/compat xen/arch/x86/oprofile xen/arch/x86/cpu/mcheck xen/common/multicall.c xen/common/event_2l.c xen/arch/x86/hypercall.c xen/arch/x86/hvm/hypercall.c xen/arch/x86/x86_64/entry.S xen/arch/x86/x86_64/mm.c xen/arch/x86/compat.c xen/include/hypercall-defs.c xen/arch/x86/traps.c"
git log --format='%H%x09%cs%x09%s' --since=2024-06-01 -- $SCOPE > $W/logs/07-staging-scope-commits.tsv
wc -l $W/logs/07-staging-scope-commits.tsv
# commits with Fixes: or XSA in message
for h in $(cut -f1 $W/logs/07-staging-scope-commits.tsv); do m=$(git show -s --format=%B $h); if echo "$m" | grep -q -E '^Fixes:|XSA-[0-9]+'; then echo -e "$h\t$(git show -s --format=%cs $h)\t$(git show -s --format=%s $h)\t$(echo "$m" | grep -E '^Fixes:|XSA-[0-9]+' | tr '\n' ' ' | cut -c1-300)"; fi; done > $W/logs/07-staging-scope-fixes.tsv
wc -l $W/logs/07-staging-scope-fixes.tsv
echo "end $(date -u +%FT%TZ)"
