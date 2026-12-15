#!/bin/bash
set -eu
L=/srv/qubes-lab/runs/completion-20261212/JQ-IF5
cd $L/work/cac
echo "== boot $(cat /proc/sys/kernel/random/boot_id) $(hostname) $(date -u +%FT%TZ)"
echo "---- qrexec requirement on main vs release4.3"
grep -n "qubes-core-qrexec" rpm_spec/*.spec* | head; git show origin/release4.3:rpm_spec/qubes-core-admin-client.spec.in 2>/dev/null | grep -n "qubes-core-qrexec" | head || true
git fetch -q origin
echo "origin/main now: $(git rev-parse origin/main)"
git checkout -q -B jq-if5-9323 if5/fix/firewall-zero-prefix-family
GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com \
  git -c commit.gpgsign=false commit -q --amend --no-verify -F $L/commit-msg-9323.txt
echo "tree old: $(git rev-parse 75080fe1740ca4ec5cb7aa2b5dbde23926ac77d8^{tree})"
echo "tree new: $(git rev-parse HEAD^{tree})"
git log -1 --format='commit %H%n parent %P%n author %an <%ae> %ad%n committer %cn <%ce>%n sig %G?%n---%n%B' HEAD
awk 'length > 72 {print "LONG LINE: " $0}' <(git log -1 --format=%B HEAD)
git branch -f fix/firewall-zero-prefix-family HEAD
git bundle create -q $L/qubes-core-admin-client-9323-judged.bundle fix/firewall-zero-prefix-family ^origin/main
git bundle verify $L/qubes-core-admin-client-9323-judged.bundle 2>&1 | tail -2; git bundle list-heads $L/qubes-core-admin-client-9323-judged.bundle
git format-patch -q -1 HEAD --stdout > $L/qubes-core-admin-client-9323-judged.patch; wc -c $L/qubes-core-admin-client-9323-judged.patch
git checkout -q --detach origin/main
