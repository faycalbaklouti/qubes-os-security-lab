#!/bin/sh
set -u
repo="$1"; n="$2"; out="$3"
mkdir -p "$out"; cd "$out" || exit 1
api() { curl -s -m 60 -H 'Accept: application/vnd.github+json' -H 'X-GitHub-Api-Version: 2022-11-28' "$1" -o "$2"; echo "$2 $(wc -c < "$2")"; }
api "https://api.github.com/repos/$repo/pulls/$n" pr.json
api "https://api.github.com/repos/$repo/pulls/$n/commits?per_page=100" commits.json
api "https://api.github.com/repos/$repo/pulls/$n/files?per_page=100" files.json
api "https://api.github.com/repos/$repo/pulls/$n/reviews?per_page=100" reviews.json
api "https://api.github.com/repos/$repo/pulls/$n/comments?per_page=100" review_comments.json
api "https://api.github.com/repos/$repo/issues/$n/comments?per_page=100" issue_comments.json
api "https://api.github.com/repos/$repo/issues/$n/timeline?per_page=100" timeline.json
date -u +%FT%TZ > fetched.at
