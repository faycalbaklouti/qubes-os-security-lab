#!/bin/bash
W=/srv/qubes-lab/runs/completion-20261212/JQ-IF5/work
cd $W/cac
echo "== boot $(cat /proc/sys/kernel/random/boot_id) $(hostname) $(date -u +%FT%TZ)"
git -c advice.detachedHead=false checkout -q --detach origin/release4.3
git -c user.name=judge -c user.email=judge@invalid cherry-pick --no-commit if5/fix/firewall-zero-prefix-family >/tmp/jq-if5-cp.out 2>&1; echo "cherry-pick rc=$?"; cat /tmp/jq-if5-cp.out; rm -f /tmp/jq-if5-cp.out
git status --short
echo "---- conflict hunks"; git diff --diff-filter=U | head -80
echo "---- staged clean parts vs release4.3 (stat)"; git diff --cached --stat
git cherry-pick --abort 2>/dev/null || git reset -q --hard; git checkout -q --detach origin/main; git status --short | head -3
cd $W/cal
echo "######## qubes-ipv4.nft chains"; grep -n "chain\|dnat\|custom" network/qubes-ipv4.nft | head -40
