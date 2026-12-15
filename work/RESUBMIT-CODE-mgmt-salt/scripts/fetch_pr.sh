#!/bin/sh
set -u
D=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-mgmt-salt
mkdir -p "$D/PR-50/live" "$D/notes"
cd "$D/PR-50/live" || exit 1
hostname; cat /proc/sys/kernel/random/boot_id; date -u +%FT%TZ
A=https://api.github.com/repos/QubesOS/qubes-mgmt-salt
f() { curl -sS -m 40 -H 'Accept: application/vnd.github+json' -o "$1" -w "$1 %{http_code} %{size_download}\n" "$2"; }
f pr.json "$A/pulls/50"
f commits.json "$A/pulls/50/commits?per_page=100"
f files.json "$A/pulls/50/files?per_page=100"
f reviews.json "$A/pulls/50/reviews?per_page=100"
f review_comments.json "$A/pulls/50/comments?per_page=100"
f issue_comments.json "$A/issues/50/comments?per_page=100"
f timeline.json "$A/issues/50/timeline?per_page=100"
f pulls_all.json "$A/pulls?state=all&per_page=20"
f issue_11412.json "https://api.github.com/repos/QubesOS/qubes-issues/issues/11412"
f issue_11412_comments.json "https://api.github.com/repos/QubesOS/qubes-issues/issues/11412/comments?per_page=100"
f issue_11412_timeline.json "https://api.github.com/repos/QubesOS/qubes-issues/issues/11412/timeline?per_page=100"
f issue_10243.json "https://api.github.com/repos/QubesOS/qubes-issues/issues/10243"
f issue_10243_comments.json "https://api.github.com/repos/QubesOS/qubes-issues/issues/10243/comments?per_page=100"
f issue_10243_timeline.json "https://api.github.com/repos/QubesOS/qubes-issues/issues/10243/timeline?per_page=100"
curl -sS -m 20 -D - -o /dev/null https://api.github.com/rate_limit | grep -i -E 'x-ratelimit-(remaining|reset)'
