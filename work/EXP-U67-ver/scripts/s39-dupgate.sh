#!/bin/bash
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
R=/srv/qubes-lab/runs/completion-20261212
exec > >(tee $V/logs/15-duplicate-gate-before-queue.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
echo "== submissions.md (mtime $(stat -c %y /srv/qubes-lab/tracker/docs/submissions.md))"
grep -n -i -E "cache.?flush|gnttab.*flush|GNTTABOP" /srv/qubes-lab/tracker/docs/submissions.md || echo "no match"
echo "== judge queue (all dirs)"
grep -rl -i -E "GNTTABOP_cache_flush|_cache_flush|cache_flush\(|flush_area_local|dcache_va_range" $R/JUDGE-QUEUE/ 2>/dev/null | grep -v "/EXP-U67-ver" || echo "no match"
echo "== other lanes since 03:50 UTC"
find $R -maxdepth 3 -newer $V/started.at \( -name "*.md" -o -name "*.json" -o -name "*.txt" \) 2>/dev/null | grep -v -E "/EXP-U67(-ver)?/" | xargs -r grep -l -i -E "GNTTABOP_cache_flush|flush_area_local|dcache_va_range" 2>/dev/null | head || true
echo "== xen-devel 2026-12 index (fresh)"
curl -fsS --max-time 120 https://lists.xenproject.org/archives/html/xen-devel/2026-12/threads.html -o /tmp/exp-u67-ver-xd.html && { grep -o -E "msg[0-9]+\.html" /tmp/exp-u67-ver-xd.html | sort -u | tail -1; grep -i -c -E "cache_flush|cache flush|cache-flush" /tmp/exp-u67-ver-xd.html; }; rm -f /tmp/exp-u67-ver-xd.html
echo "== XSA list head"
curl -fsS --max-time 60 https://xenbits.xen.org/xsa/ | grep -o -E "XSA-5[0-9][0-9]" | sort -u | tail -2
