#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
X=$V/src/xen.git
exec > >(tee $V/logs/02-apply-and-cacheflush-code.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
T=$V/src/x-4.19.6-9
rm -rf $T && mkdir -p $T && git -C $X archive RELEASE-4.19.6 | tar -x -C $T
cd $T
n=0; fail=0
for p in $(grep -E '^Patch[0-9]+:' $V/src/vmm-r43/xen.spec.in | awk '{print $2}'); do
  n=$((n+1))
  if ! patch -p1 -s --no-backup-if-mismatch < $V/src/vmm-r43/$p > /tmp/exp-u67-ver-patch.out 2>&1; then fail=$((fail+1)); echo "PATCH FAIL $p"; cat /tmp/exp-u67-ver-patch.out | head -5; fi
done
rm -f /tmp/exp-u67-ver-patch.out
echo "applied=$n failed=$fail"
echo "--- Qubes patches touching the cache-flush path or grant_table.c:"
grep -l -E "cache_flush|flushtlb|dcache_va_range|grant_table\.c|GNTTABOP" $V/src/vmm-r43/*.patch
echo "--- 5642a6055c on each branch?"
git -C $X log -1 --format='%H%n%an <%ae>%n%ad%n%s%n%n%b' 5642a6055c 2>&1 | head -40
for b in stable-4.19 stable-4.20 stable-4.21 stable-4.22 staging; do
  c=$(git -C $X log --format='%h %s' $b -- xen/common/grant_table.c xen/arch/x86/include/asm/flushtlb.h | grep -i -E "cache.?flush" | head -5)
  echo "[$b] commits mentioning cache flush on grant_table.c/flushtlb.h:"; echo "$c"
  git -C $X merge-base --is-ancestor 5642a6055c $b && echo "[$b] contains 5642a6055c" || echo "[$b] does NOT contain 5642a6055c"
done
for spec in "4.19.6-9:WT" "stable-4.19:stable-4.19" "stable-4.20:stable-4.20" "stable-4.21:stable-4.21" "staging:staging"; do
  lab=${spec%%:*}; ref=${spec##*:}
  get() { if [ "$ref" = WT ]; then cat $T/$1; else git -C $X show $ref:$1; fi; }
  echo; echo "################ $lab ################"
  echo "== grant_table.c _cache_flush"
  get xen/common/grant_table.c > /tmp/exp-u67-ver-gt.c
  s=$(grep -n '^static int _cache_flush' /tmp/exp-u67-ver-gt.c | cut -d: -f1)
  [ -n "$s" ] && sed -n "${s},$((s+80))p" /tmp/exp-u67-ver-gt.c | nl -v $s -ba | sed -n '1,81p' || echo "(no _cache_flush)"
  echo "== grant_table.c case GNTTABOP_cache_flush"
  grep -n -B2 -A3 'case GNTTABOP_cache_flush' /tmp/exp-u67-ver-gt.c
  grep -n 'HAS_GRANT_CACHE_FLUSH' /tmp/exp-u67-ver-gt.c
  echo "== x86 flushtlb.h dcache helpers"
  get xen/arch/x86/include/asm/flushtlb.h > /tmp/exp-u67-ver-fh.h
  s=$(grep -n 'invalidate_dcache_va_range' /tmp/exp-u67-ver-fh.h | head -1 | cut -d: -f1)
  [ -n "$s" ] && sed -n "$((s-2)),$((s+20))p" /tmp/exp-u67-ver-fh.h | nl -v $((s-2)) -ba || echo "(no dcache helpers in x86 flushtlb.h)"
  echo "== x86 flushtlb.c flush_area_local FLUSH_CACHE part + cache_flush"
  get xen/arch/x86/flushtlb.c > /tmp/exp-u67-ver-fc.c
  s=$(grep -n 'if ( flags & (FLUSH_CACHE' /tmp/exp-u67-ver-fc.c | head -1 | cut -d: -f1)
  [ -n "$s" ] && sed -n "${s},$((s+28))p" /tmp/exp-u67-ver-fc.c | nl -v $s -ba
  s=$(grep -n '^void cache_flush' /tmp/exp-u67-ver-fc.c | head -1 | cut -d: -f1)
  [ -n "$s" ] && sed -n "${s},$((s+32))p" /tmp/exp-u67-ver-fc.c | nl -v $s -ba
  echo "== hvm_grant_table_op"
  get xen/arch/x86/hvm/hypercall.c | grep -n -A16 '^static long hvm_grant_table_op'
  echo "== map_domain_page head"
  get xen/arch/x86/domain_page.c | grep -n -A22 '^void \*map_domain_page(mfn_t mfn)'
done
rm -f /tmp/exp-u67-ver-gt.c /tmp/exp-u67-ver-fh.h /tmp/exp-u67-ver-fc.c
