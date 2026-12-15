#!/bin/sh
D=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-mgmt-salt/PR-50/live
cd "$D" || exit 1
A=https://api.github.com/repos/QubesOS/qubes-mgmt-salt
f() { curl -sS -m 40 -H 'Accept: application/vnd.github+json' -o "$1" -w "$1 %{http_code} %{size_download}\n" "$2"; }
for n in 48 49; do
f pr${n}_reviews.json "$A/pulls/$n/reviews?per_page=100"
f pr${n}_review_comments.json "$A/pulls/$n/comments?per_page=100"
f pr${n}_issue_comments.json "$A/issues/$n/comments?per_page=100"
done
f issue_4984.json "https://api.github.com/repos/QubesOS/qubes-issues/issues/4984"
f issue_4984_comments.json "https://api.github.com/repos/QubesOS/qubes-issues/issues/4984/comments?per_page=100"
f search_dispmgmt.json "https://api.github.com/search/issues?q=repo:QubesOS/qubes-issues+disp-mgmt&per_page=50"
f search_ours.json "https://api.github.com/search/issues?q=author:faycalbaklouti+disp-mgmt&per_page=50"
f search_salt_prs.json "https://api.github.com/search/issues?q=repo:QubesOS/qubes-mgmt-salt+is:pr+is:open&per_page=50"
f search_ansible.json "https://api.github.com/search/issues?q=org:QubesOS+disp-mgmt+is:pr&per_page=50"
curl -sS -m 20 -D - -o /dev/null https://api.github.com/rate_limit | grep -i -E 'x-ratelimit-(remaining|reset)'
