#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
OUT=$V/logs/10-xen-devel-cacheflush-threads.log
exec > >(tee $OUT) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
D=$V/logs/xen-devel-msgs; mkdir -p $D
for ym in 2025-05 2026-10 2026-11; do
  grep -o -E 'href="msg[0-9]+\.html"[^<]*<[^>]*>[^<]*' $V/logs/xen-devel-idx/$ym.html >/dev/null
  grep -i -E "cache_flush|cache flush|cache-flush" $V/logs/xen-devel-idx/$ym.html | grep -o -E 'msg[0-9]+\.html' | sort -u | while read m; do
    f=$D/$ym-$m
    [ -s $f ] || curl -fsS --max-time 60 -o $f https://lists.xenproject.org/archives/html/xen-devel/$ym/$m
    subj=$(grep -o -E '<title>[^<]*' $f | sed 's/<title>//' | head -1)
    from=$(grep -i -m1 -o -E 'From</em>: [^<]*' $f | head -1)
    echo "== $ym/$m | $subj | $from"
    sed -e 's/<[^>]*>//g' $f | grep -i -n -E "unaligned|offset|page boundary|next page|cross|beyond|past the|align|PAGE_SIZE|sub-page|whole page|crash|fault" | head -8
  done
done
