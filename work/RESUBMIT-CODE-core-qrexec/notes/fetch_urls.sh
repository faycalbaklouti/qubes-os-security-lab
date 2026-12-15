#!/bin/sh
set -u
out="$1"; list="$2"
mkdir -p "$out"; cd "$out" || exit 1
while IFS='|' read -r name url; do
  [ -n "$name" ] || continue
  curl -s -m 60 -H 'Accept: application/vnd.github+json' -H 'X-GitHub-Api-Version: 2022-11-28' "$url" -o "$name"
  echo "$name $(wc -c < "$name")"
  sleep 1
done < "$list"
date -u +%FT%TZ > fetched.at
