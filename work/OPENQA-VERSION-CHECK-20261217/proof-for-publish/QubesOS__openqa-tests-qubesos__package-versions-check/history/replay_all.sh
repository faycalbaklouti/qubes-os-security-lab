#!/bin/sh
for f in /hist/*.txt /data/synthetic-*.txt; do
  r=$(perl /r.pl /t "$f" 2>&1)
  printf '%s %s\n' "$(basename "$f")" "$(printf '%s' "$r" | grep '^RESULT' )"
  case "$r" in *record_info*) printf '%s\n' "$r" | grep -v '^RESULT' | sed 's/^/    /';; esac
done
