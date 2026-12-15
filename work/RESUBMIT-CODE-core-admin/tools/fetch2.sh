#!/bin/sh
set -u
T=/tmp/rcca-fetch-$$
mkdir -p $T
hostname > $T/host.txt; cat /proc/sys/kernel/random/boot_id >> $T/host.txt; date -u +%FT%TZ >> $T/host.txt
get() {
  code=$(curl -s -m 40 -o "$T/$1" -w '%{http_code}' -H 'Accept: application/vnd.github+json' "$2")
  echo "$1 http=$code bytes=$(wc -c < "$T/$1")"
}
R=https://api.github.com/repos/QubesOS/qubes-core-admin
I=https://api.github.com/repos/QubesOS/qubes-issues
for n in 1000 1029 1032 1036 1033; do
  get pr-$n-pr.json $R/pulls/$n
  get pr-$n-reviews.json "$R/pulls/$n/reviews?per_page=100"
  get pr-$n-review-comments.json "$R/pulls/$n/comments?per_page=100"
  get pr-$n-issue-comments.json "$R/issues/$n/comments?per_page=100"
done
for n in 1000 1029 1032 1036; do
  get pr-$n-timeline.json "$R/issues/$n/timeline?per_page=100"
done
for n in 11318 6829 10459 11358 11414; do
  get qi-$n-issue.json $I/issues/$n
  get qi-$n-comments.json "$I/issues/$n/comments?per_page=100"
done
curl -s -m 20 https://api.github.com/rate_limit | head -c 300 > $T/rate.txt
tar czf /tmp/rcca-fetch.tgz -C $T .
rm -rf $T
echo DONE
