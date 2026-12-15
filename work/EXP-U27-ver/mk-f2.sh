#!/bin/bash
# EXP-U27-ver: finding-02 branches in the lane's clone of qubes-core-agent-linux (aws)
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver; L=/srv/qubes-lab/runs/completion-20261212/EXP-U27
mkdir -p $V/f2 $V/logs; cd $V/src/qubes-core-agent-linux
exec > $V/logs/f2-branches.log 2>&1
echo "== $(date -u +%FT%TZ) $(hostname)"
git config user.name faycalbaklouti; git config user.email 133955468+faycalbaklouti@users.noreply.github.com; git config commit.gpgsign false
MAIN=$(git rev-parse origin/main); echo "origin/main $MAIN"
git checkout -q -f -B u27v-f2 $MAIN && python3 $V/apply-f2.py && git add -A && git commit -q -F $V/f2-commit-msg.txt
echo "reviewed fix: $(git rev-parse HEAD)"; git show --stat --format='%an <%ae>%n%s' HEAD | head -8
git diff $MAIN HEAD
mkdir -p $V/f2/reviewed $V/f2/requires $V/f2/stock
git show HEAD:vm-systemd/network-proxy-setup.sh > $V/f2/reviewed/network-proxy-setup.sh
git show HEAD:vm-systemd/qubes-network.service > $V/f2/reviewed/qubes-network.service
git show $MAIN:vm-systemd/network-proxy-setup.sh > $V/f2/stock/network-proxy-setup.sh
git show $MAIN:vm-systemd/qubes-network.service > $V/f2/stock/qubes-network.service
rm -rf $V/f2/patch; git format-patch -1 HEAD -o $V/f2/patch > /dev/null; git bundle create $V/f2/qubes-core-agent-linux-forwarding-needs-firewall.bundle $MAIN..u27v-f2 2>/dev/null
echo "--- EXP-U27's Requires= variant (their patch on main)"
git checkout -q -f -B u27-requires $MAIN && git am -q $L/finding-02/patch/0001-network-enable-forwarding-only-after-qubes-firewall-.patch && git show HEAD:vm-systemd/qubes-network.service > $V/f2/requires/qubes-network.service && git diff $MAIN HEAD
git checkout -q -f u27v-f2
sha256sum $V/f2/*/*
echo "--- shellcheck"; which shellcheck && shellcheck -e SC1117 -x -s sh $V/f2/reviewed/network-proxy-setup.sh; echo "shellcheck rc=$?"
sh -n $V/f2/reviewed/network-proxy-setup.sh && echo SH_SYNTAX_OK
systemd-analyze verify $V/f2/reviewed/qubes-network.service 2>&1 | grep -v -e "network-proxy" -e "Command .* is not executable" | head -5; echo "systemd-analyze done"
