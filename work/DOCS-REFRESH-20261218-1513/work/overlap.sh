#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
cd $R
for d in DOCS-* FINDINGS-*; do
  [ -d "$d" ] || continue
  [ "$d" = DOCS-REFRESH-20261218-1513 ] && continue
  [ -f "$d/PUBLISHED.md" ] && continue
  st=$(head -c 60 "$d/STATUS" 2>/dev/null | head -n1)
  [ -s "$d/docs.patch" ] || { [ -z "$st" ] && echo "RUNNING-NO-PATCH $d"; continue; }
  hits=$(grep -E '^\+\+\+ b/' "$d/docs.patch" | sed 's#^+++ b/##' | grep -x -F -f /tmp/docs-refresh-1513-files.txt | tr '\n' ' ')
  [ -n "$hits" ] && echo "UNPUBLISHED $d [$st] touches: $hits"
done
echo scan-done
