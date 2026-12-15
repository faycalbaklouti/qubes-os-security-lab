#!/bin/bash
cd /srv/qubes-lab/repos
n=0
for d in */; do
  d=${d%/}
  [ -d "$d/.git" ] || continue
  n=$((n+1))
  ref=$(git -C "$d" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)
  [ -n "$ref" ] || ref=$(git -C "$d" rev-parse -q --verify origin/main >/dev/null 2>&1 && echo origin/main || echo HEAD)
  out=$(git -C "$d" grep -n -I -E 'qubes\.Log|log-backend|vm-log|sys-log|QubesLog|qubes-log-sender|log_backend' "$ref" -- . 2>/dev/null | grep -v -E '\.po:|\.pot:|debian/changelog|/locale/' | head -40)
  if [ -n "$out" ]; then
    echo "### $d @ $ref $(git -C "$d" rev-parse --short "$ref") ($(git -C "$d" log -1 --format=%cI "$ref"))"
    echo "$out" | cut -c1-260
  fi
done
echo "repos scanned: $n"
