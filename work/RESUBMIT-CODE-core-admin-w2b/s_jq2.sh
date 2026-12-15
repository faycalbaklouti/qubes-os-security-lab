#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE || exit 1
echo "== held (newest 25)"; ls -lt held | head -26
echo "== held notes that mention Gemini or replace"; grep -l -i 'gemini\|replace' held/*.md 2>/dev/null | head -20
echo "== items whose kind is pr-keep or pr-revision"
grep -l -E '"kind": *"(pr-keep|pr-revision)"' items/*.json 2>/dev/null | head -20
echo "== newest items"; ls -lt items | head -15
f=$(grep -l -E '"kind": *"pr-revision"' items/*.json 2>/dev/null | head -1)
[ -n "$f" ] && { echo "=== example $f"; cat "$f"; }
f=$(grep -l -E '"kind": *"pr-keep"' items/*.json 2>/dev/null | grep -v core-admin-w2b | head -1)
[ -n "$f" ] && { echo "=== example $f"; cat "$f"; }
echo "== worker scripts that read the queue"; ls /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/.. | grep -i -E 'judge|JQ' | head -20
