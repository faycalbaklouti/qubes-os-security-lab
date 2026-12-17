#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
X=$V/src/xen.git
T=$V/src/x-4.19.6-9
exec > >(tee $V/logs/04-directmap-teardown-libxl.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
echo "######## 4.19.6-9 setup.c: RAM walk that builds the directmap"
s=$(grep -n 'Walk every RAM region and map it in its entirety' $T/xen/arch/x86/setup.c | cut -d: -f1)
sed -n "$((s-2)),$((s+75))p" $T/xen/arch/x86/setup.c | nl -v $((s-2)) -ba
echo "######## 4.19.6-9 setup.c: superpage pass"
grep -n -A30 'Iterate backwards over all superpage-aligned RAM regions' $T/xen/arch/x86/setup.c | head -45
echo "######## 4.19.6-9 domain_page.c: mapcache allocation path"
sed -n 84,170p $T/xen/arch/x86/domain_page.c | nl -v 84 -ba
echo "######## 4.19.6-9 domain.c: domain_teardown + domain_kill"
s=$(grep -n '^static int domain_teardown' $T/xen/common/domain.c | cut -d: -f1); sed -n "${s},$((s+75))p" $T/xen/common/domain.c | nl -v $s -ba
s=$(grep -n '^int domain_kill' $T/xen/common/domain.c | cut -d: -f1); sed -n "${s},$((s+70))p" $T/xen/common/domain.c | nl -v $s -ba
echo "######## 4.19.6-9 x86 domain.c: domain_relinquish_resources head"
s=$(grep -n '^int domain_relinquish_resources' $T/xen/arch/x86/domain.c | cut -d: -f1); sed -n "${s},$((s+60))p" $T/xen/arch/x86/domain.c | nl -v $s -ba
echo "######## staging domain.c: domain_kill order"
git -C $X show staging:xen/common/domain.c > /tmp/exp-u67-ver-d.c
s=$(grep -n '^int domain_kill' /tmp/exp-u67-ver-d.c | cut -d: -f1); sed -n "${s},$((s+50))p" /tmp/exp-u67-ver-d.c | nl -v $s -ba
rm -f /tmp/exp-u67-ver-d.c
echo "######## history: where gnttab_release_mappings(d) was called"
git -C $X log --reverse --format='%h %ad %s' --date=short -S'gnttab_release_mappings(d)' -- xen/common/domain.c | head -20
for c in $(git -C $X log --reverse --format=%h -S'gnttab_release_mappings(d)' -- xen/common/domain.c | head -6); do echo "--- at $c:"; git -C $X show $c:xen/common/domain.c 2>/dev/null | grep -n -B6 -A8 'gnttab_release_mappings(d)' | head -30; done
echo "--- 4.14 (pre-XSA-380) for comparison:"
git -C $X show RELEASE-4.14.0:xen/common/domain.c 2>/dev/null | grep -n -B8 -A10 'gnttab_release_mappings(d)' | head -30 || true
