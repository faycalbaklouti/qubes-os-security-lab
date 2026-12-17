#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
T=$V/src/x-4.19.6-9
R=/srv/qubes-lab/runs/completion-20261212
exec > >(tee $V/logs/06-deassign-failures-and-dup-search.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
echo "######## 4.19.6-9 deassign_device()"
F=$T/xen/drivers/passthrough/pci.c
s=$(grep -n '^int deassign_device' $F | cut -d: -f1); sed -n "${s},$((s+75))p" $F | nl -v $s -ba
echo "######## iommu_quarantine default and ATS default"
grep -n -E "iommu_quarantine\s*=|bool __read_mostly iommu_quarantine|opt_ats|ats.*=.*false|IOMMU_quarantine_" $T/xen/drivers/passthrough/iommu.c $T/xen/drivers/passthrough/ats.c 2>/dev/null | head
echo "######## VT-d QI timeout behaviour"
grep -n -B2 -A4 "timed out" $T/xen/drivers/passthrough/vtd/qinval.c | head -30
echo "######## DUPLICATE SEARCH: tracker"
cd /srv/qubes-lab/tracker && git log -1 --format='tracker HEAD %h %cd' && grep -rIl -i -E "GNTTABOP_cache_flush|gnttab_cache_flush|_cache_flush\(|flush_area_local|dcache_va_range" --exclude-dir=.git . | head -30
echo "--- submissions.md"
grep -n -i -E "cache.?flush|gnttab|grant" /srv/qubes-lab/tracker/docs/submissions.md | head -20
echo "######## DUPLICATE SEARCH: judge queue"
grep -rIl -i -E "GNTTABOP_cache_flush|cache_flush|flush_area_local|dcache_va_range" $R/JUDGE-QUEUE/items $R/JUDGE-QUEUE/held $R/JUDGE-QUEUE/done $R/JUDGE-QUEUE/claimed $R/JUDGE-QUEUE/held-archive $R/JUDGE-QUEUE/held-released 2>/dev/null | head -20
echo "######## DUPLICATE SEARCH: earlier lanes (SUMMARY/findings/report files)"
grep -rIl -i -E "GNTTABOP_cache_flush|gnttab_cache_flush|flush_area_local|dcache_va_range" --include=*.md --include=*.json --include=*.txt $R 2>/dev/null | grep -v -E "/EXP-U67(-ver)?/" | head -40
echo "######## teardown-order lead in other lanes"
grep -rIl -i -E "gnttab_release_mappings" --include=*.md --include=*.json $R 2>/dev/null | grep -v -E "/EXP-U67(-ver)?/" | head -20
