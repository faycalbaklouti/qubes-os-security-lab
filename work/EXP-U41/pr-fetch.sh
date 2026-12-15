#!/bin/bash
set -u
D=/srv/qubes-lab/runs/completion-20261212/EXP-U41/pr1013
mkdir -p $D && cd $D
echo "fetched $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)" > FETCHED.txt
H='Accept: application/vnd.github+json'
for e in "pulls/1013 pr.json" "pulls/1013/comments?per_page=100 review-comments.json" "pulls/1013/reviews?per_page=100 reviews.json" "issues/1013/comments?per_page=100 issue-comments.json" "issues/1013/timeline?per_page=100 timeline.json"; do
  set -- $e
  code=$(curl -s -m 40 -H "$H" -A exp-u41-lane -o "$2" -w '%{http_code}' "https://api.github.com/repos/QubesOS/qubes-core-admin/$1")
  echo "$1 -> $2 http=$code bytes=$(wc -c < $2)" | tee -a FETCHED.txt
done
ls -la $D
