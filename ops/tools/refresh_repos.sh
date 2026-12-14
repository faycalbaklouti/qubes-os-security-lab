#!/bin/bash
set -u
REPOS=${REPOS:-/srv/qubes-lab/repos}
OUT=${1:-/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA/$(date -u +%Y%m%dT%H%MZ)}
mkdir -p "$OUT"
printf 'repo\tdefault_branch\told_sha\tnew_sha\tnew_commits\tstatus\n' > "$OUT/delta.tsv"
fetch_one() {
  local d=$1 name def old new n st
  name=$(basename "$d")
  cd "$d" || return 0
  def=$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')
  [ -n "$def" ] || def=$(git for-each-ref --format='%(refname:lstrip=3)' refs/remotes/origin/main refs/remotes/origin/master | head -n 1)
  [ -n "$def" ] || def=main
  old=$(git rev-parse -q --verify "refs/remotes/origin/$def" 2>/dev/null || echo none)
  if timeout 180 git fetch --prune --quiet origin 2>"$OUT/$name.fetch.err"; then st=ok; rm -f "$OUT/$name.fetch.err"; else st=fetch_failed; fi
  new=$(git rev-parse -q --verify "refs/remotes/origin/$def" 2>/dev/null || echo none)
  n=0
  if [ "$old" != none ] && [ "$new" != none ] && [ "$old" != "$new" ]; then
    n=$(git rev-list --count "$old..$new" 2>/dev/null || echo '?')
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$def" "${old:0:12}" "${new:0:12}" "$n" "$st"
}
export -f fetch_one
export OUT
find "$REPOS" -mindepth 1 -maxdepth 1 -type d -exec test -d '{}/.git' ';' -print | sort |
  xargs -P 8 -I{} bash -c 'fetch_one "$1"' _ {} | sort >> "$OUT/delta.tsv"
total=$(($(wc -l < "$OUT/delta.tsv") - 1))
changed=$(awk -F'\t' 'NR > 1 && $5 != "0"' "$OUT/delta.tsv" | wc -l)
failed=$(grep -c 'fetch_failed' "$OUT/delta.tsv")
ln -sfn "$OUT" "$(dirname "$OUT")/latest"
echo "REFRESH-DONE repos=$total changed=$changed failed=$failed out=$OUT"
