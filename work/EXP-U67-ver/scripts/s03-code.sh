#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
X=$V/src/xen.git
T=$V/src/x-4.19.6-9
exec > >(tee $V/logs/03-flush-area-local-and-hvm-whitelist.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
for spec in "4.19.6-9:WT" "stable-4.19:stable-4.19" "stable-4.20:stable-4.20" "staging:staging"; do
  lab=${spec%%:*}; ref=${spec##*:}
  get() { if [ "$ref" = WT ]; then cat $T/$1; else git -C $X show $ref:$1; fi; }
  echo; echo "################ $lab ################"
  get xen/arch/x86/flushtlb.c > /tmp/exp-u67-ver-fc.c
  s=$(grep -n '^unsigned int flush_area_local' /tmp/exp-u67-ver-fc.c | cut -d: -f1)
  e=$(awk -v s=$s 'NR>s && /^}/ {print NR; exit}' /tmp/exp-u67-ver-fc.c)
  echo "== flush_area_local lines $s-$e"; sed -n "${s},${e}p" /tmp/exp-u67-ver-fc.c | nl -v $s -ba
  echo "== FLUSH_ORDER / FLUSH_CACHE defs"; get xen/arch/x86/include/asm/flushtlb.h | grep -n -E "define FLUSH_(ORDER|CACHE|ORDER_MASK|VA_VALID)"
  echo "== hvm grant op whitelist"; get xen/arch/x86/hvm/hypercall.c | grep -n -B3 -A20 'grant_table_op(' | head -40
done
rm -f /tmp/exp-u67-ver-fc.c
