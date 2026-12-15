#!/bin/bash
# EXP-U27-ver: final finding-02 branch (narrower check) in the lane's clone of qubes-core-agent-linux (aws)
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver
cd $V/src/qubes-core-agent-linux || { echo "no clone at $V/src/qubes-core-agent-linux"; exit 1; }
exec > $V/logs/f2-final-branch.log 2>&1
echo "== $(date -u +%FT%TZ) $(hostname)"
git config user.name faycalbaklouti; git config user.email 133955468+faycalbaklouti@users.noreply.github.com; git config commit.gpgsign false
MAIN=$(git rev-parse origin/main); echo "origin/main $MAIN"
git checkout -q -f -B u27v-f2-final $MAIN && python3 $V/apply-f2b.py && git add -A && git commit -q -F $V/f2b-commit-msg.txt
echo "final fix: $(git rev-parse HEAD)"; git show --stat --format='%an <%ae>%n%s' HEAD | head -8
git diff $MAIN HEAD
mkdir -p $V/f2/final $V/f2/repo-form
git show HEAD:vm-systemd/network-proxy-setup.sh > $V/f2/repo-form/final-network-proxy-setup.sh
git show HEAD:vm-systemd/qubes-network.service > $V/f2/final/qubes-network.service
sed '1s|^#!/bin/sh$|#!/usr/bin/sh|' $V/f2/repo-form/final-network-proxy-setup.sh > $V/f2/final/network-proxy-setup.sh
echo "--- stock install-form vs final install-form:"; diff -u $V/f2/stock/network-proxy-setup.sh $V/f2/final/network-proxy-setup.sh
echo "--- hunk identical to the commit's hunk:"; diff <(diff $V/f2/repo-form/stock-network-proxy-setup.sh $V/f2/repo-form/final-network-proxy-setup.sh) <(diff $V/f2/stock/network-proxy-setup.sh $V/f2/final/network-proxy-setup.sh) && echo SAME_HUNK
echo "--- unit: final vs the earlier variant:"; cmp $V/f2/final/qubes-network.service $V/f2/reviewed/qubes-network.service && echo UNIT_SAME_AS_EARLIER_VARIANT
rm -rf $V/f2/patch-final; git format-patch -1 HEAD -o $V/f2/patch-final > /dev/null
git bundle create $V/f2/qubes-core-agent-linux-forwarding-waits-for-firewall.bundle $MAIN..u27v-f2-final 2>/dev/null; git bundle list-heads $V/f2/qubes-core-agent-linux-forwarding-waits-for-firewall.bundle
sha256sum $V/f2/final/* $V/f2/repo-form/final-* $V/f2/patch-final/*
echo "--- shellcheck"; which shellcheck && shellcheck -e SC1117 -x -s sh $V/f2/repo-form/final-network-proxy-setup.sh; echo "shellcheck rc=$?"
sh -n $V/f2/final/network-proxy-setup.sh && echo SH_SYNTAX_OK
systemd-analyze verify $V/f2/final/qubes-network.service 2>&1 | grep -v -e "network-proxy" -e "Command .* is not executable" | head -5; echo "systemd-analyze done"
