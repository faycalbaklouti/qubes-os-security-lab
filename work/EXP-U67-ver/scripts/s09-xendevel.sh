#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
OUT=$V/logs/09-xen-devel-subject-search.log
exec > >(tee $OUT) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
mkdir -p $V/logs/xen-devel-idx
for ym in 2025-03 2025-04 2025-05 2025-06 2025-07 2025-08 2025-09 2025-10 2025-11 2025-12 2026-01 2026-02 2026-03 2026-04 2026-05 2026-06 2026-07 2026-08 2026-09 2026-10 2026-11 2026-12; do
  f=$V/logs/xen-devel-idx/$ym.html
  curl -fsS --max-time 120 -o $f https://lists.xenproject.org/archives/html/xen-devel/$ym/threads.html || { echo "$ym fetch failed"; continue; }
  n=$(grep -c -i -E "cache_flush|cache flush|cache-flush" $f)
  echo "$ym bytes=$(stat -c%s $f) cache-flush-subject-lines=$n"
  grep -i -E "cache_flush|cache flush|cache-flush" $f | sed -e 's/<[^>]*>//g' | sed -e 's/^ *//' | head -12
done
