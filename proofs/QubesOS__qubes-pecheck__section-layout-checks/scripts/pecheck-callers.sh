#!/bin/bash
set -u

if [ $# -ne 1 ]; then
    echo "Usage: $0 <directory that holds git clones>" >&2
    exit 1
fi
cd "$1" || exit 1

echo "pecheck caller search $(date -u +%FT%TZ), $(git --version)"
n=0
hits=0
for r in */; do
    r=${r%/}
    ref=$(git -C "$r" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null)
    if [ -z "$ref" ]; then
        ref=$(git -C "$r" for-each-ref --format='%(refname:short)' refs/remotes/origin | grep -E '/(main|master|for-review)$' | head -1)
    fi
    if [ -z "$ref" ]; then
        echo "SKIPPED $r: no default branch found"
        continue
    fi
    n=$((n + 1))
    files=$(git -C "$r" grep -I -l -i -w pecheck "$ref" -- 2>/dev/null | sed "s#^$ref:##" | tr '\n' ' ')
    printf '%s %s %s: %s\n' "$(git -C "$r" remote get-url origin)" "${ref#origin/}" "$(git -C "$r" rev-parse --short "$ref")" "${files:-no match}"
    if [ -n "$files" ]; then
        hits=$((hits + 1))
    fi
done
echo "repositories searched: $n, with a match: $hits"
echo "PECHECK_CALLERS_DONE"
