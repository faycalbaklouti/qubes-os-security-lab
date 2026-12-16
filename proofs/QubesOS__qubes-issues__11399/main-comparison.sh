#!/bin/sh
# Compare the policy-handler exit handling in daemon/qrexec-daemon.c between
# the v4.3.15 tag (the shipped 4.3.15 package) and the current main branch.
# Run from a clone of https://github.com/QubesOS/qubes-core-qrexec.
set -e
run() { printf '$ %s\n' "$*"; sh -c "$*"; }
run 'git fetch -q origin'
run 'git rev-parse "v4.3.15^{commit}"'
run 'git log -1 --format="%H %cs" origin/main'
run 'git diff --stat v4.3.15 origin/main -- daemon/qrexec-daemon.c'
run 'git diff -U0 v4.3.15 origin/main -- daemon/qrexec-daemon.c | grep "^@@"'
run 'git show v4.3.15:daemon/qrexec-daemon.c | sed -n 815,845p > /tmp/v4.3.15-815-845.c'
run 'git show origin/main:daemon/qrexec-daemon.c | sed -n 815,845p > /tmp/main-815-845.c'
run 'diff /tmp/v4.3.15-815-845.c /tmp/main-815-845.c && echo "lines 815-845: identical"'
run 'sed -n 8,29p /tmp/main-815-845.c'
