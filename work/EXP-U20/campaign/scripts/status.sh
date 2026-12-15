#!/bin/bash
# one line per campaign job: corpus size, crash/timeout/oom artifacts, last coverage line
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
for j in "$D"/campaign/*/*/; do
  [ -d "$j" ] || continue
  v=$(basename "$(dirname "$j")"); t=$(basename "$j")
  printf '%s/%s corpus=%s crash=%s timeout=%s oom=%s %s\n' "$v" "$t" \
    "$(ls "$j/corpus" 2>/dev/null | wc -l)" \
    "$(ls "$j/artifacts" 2>/dev/null | grep -cE '^crash-[0-9a-f]+$')" \
    "$(ls "$j/artifacts" 2>/dev/null | grep -cE '^timeout-[0-9a-f]+$')" \
    "$(ls "$j/artifacts" 2>/dev/null | grep -cE '^oom-[0-9a-f]+$')" \
    "$(grep -aoE 'cov: [0-9]+ ft: [0-9]+' "$j/fuzz.log" 2>/dev/null | tail -1)"
done
df -h /srv | tail -1 | awk '{print "disk used=" $3 " avail=" $4 " use=" $5}'
