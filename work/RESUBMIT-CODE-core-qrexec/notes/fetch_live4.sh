#!/bin/sh
set -u
out="$1"
mkdir -p "$out"
cd "$out" || exit 1
api() {
    curl -s -m 60 -H 'Accept: application/vnd.github+json' -H 'X-GitHub-Api-Version: 2022-11-28' "$1" -o "$2"
    echo "$2 $(wc -c < "$2")"
    sleep 1
}
R=https://api.github.com/repos/QubesOS/qubes-core-qrexec
api "$R/pulls/263" pulls_263.json
api "$R/pulls/263/commits?per_page=100" pulls_263_commits.json
api "$R/pulls/263/reviews?per_page=100" pulls_263_reviews.json
api "$R/pulls/263/comments?per_page=100" pulls_263_comments.json
api "$R/issues/263/comments?per_page=100" issues_263_comments.json
api "$R/issues/263/timeline?per_page=100" issues_263_timeline.json
api "https://api.github.com/repos/QubesOS/qubes-issues/issues/10914" issue_10914.json
api "https://api.github.com/repos/QubesOS/qubes-issues/issues/10914/comments?per_page=100" issue_10914_comments.json
api "https://api.github.com/repos/QubesOS/qubes-issues/issues/10914/timeline?per_page=100" issue_10914_timeline.json
api "https://api.github.com/search/issues?q=repo:QubesOS/qubes-core-qrexec+is:pr+RemoteVM&per_page=100&sort=updated" search_remotevm.json
api "https://api.github.com/search/issues?q=repo:QubesOS/qubes-core-qrexec+is:pr+transport_rpc&per_page=100&sort=updated" search_transport.json
api "https://api.github.com/search/issues?q=org:QubesOS+10914+RemoteVM&per_page=100&sort=updated" search_10914.json
git ls-remote https://github.com/QubesOS/qubes-core-qrexec refs/heads/main refs/heads/release4.3 refs/pull/263/head > ls-remote-upstream.txt 2>&1
git ls-remote https://github.com/faycalbaklouti/qubes-core-qrexec refs/heads/fix/remotevm-transport-target > ls-remote-fork.txt 2>&1
date -u +%FT%TZ > FETCHED
grep -l -i "rate limit" *.json 2>/dev/null | sed 's/^/RATE-LIMITED /'
echo "fetch done"
