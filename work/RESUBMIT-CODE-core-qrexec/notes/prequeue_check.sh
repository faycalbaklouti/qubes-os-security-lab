#!/bin/sh
set -u
out=/tmp/rq263-prequeue
rm -rf "$out"
mkdir -p "$out"
cd "$out" || exit 1
curl -s -m 60 -H 'Accept: application/vnd.github+json' -H 'X-GitHub-Api-Version: 2022-11-28' \
    https://api.github.com/repos/QubesOS/qubes-core-qrexec/pulls/263 -o pulls_263.json
git ls-remote https://github.com/QubesOS/qubes-core-qrexec refs/heads/main refs/pull/263/head > ls-remote-upstream.txt 2>&1
date -u +%FT%TZ > FETCHED
tar cf - .
cd /
rm -rf "$out"
