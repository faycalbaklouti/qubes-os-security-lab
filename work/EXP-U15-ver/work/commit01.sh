#!/bin/bash
set -eu
cd /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/src/whonix-firewall
git checkout -q master
git branch -D u15-lockdown-atomic 2>/dev/null || true
git checkout -q -b u15-lockdown-atomic 919cbd6973baddadbe5de26a5b292d3c031c22db
python3 /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/mkpatch01.py usr/libexec/whonix-firewall/enable-firewall
bash -n usr/libexec/whonix-firewall/enable-firewall && echo "bash -n: ok"
(shellcheck -x usr/libexec/whonix-firewall/enable-firewall && echo "shellcheck: clean") || echo "shellcheck: findings above"
git -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com \
  commit -q -a -F /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/msg01.txt
git log -1 --format='%H%nauthor: %an <%ae>%ncommitter: %cn <%ce>%n%B'
git diff --stat HEAD~1 HEAD
mkdir -p /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/finding-01/patch
git format-patch -1 --stdout > /srv/qubes-lab/runs/completion-20261212/EXP-U15-ver/finding-01/patch/0001-enable-firewall-load-the-lockdown-ruleset-in-one-transaction.patch
echo "--- applies to 19.5-1 (current stable) and 18.9-1 (R4.3.2 template)?"
for t in 19.5-1 18.9-1; do git diff HEAD~1 HEAD | (git stash -q 2>/dev/null; git checkout -q $t 2>/dev/null; git apply --check - && echo "$t: applies" || echo "$t: DOES NOT APPLY"; git checkout -q u15-lockdown-atomic); done
grep -rn "enable-firewall\|firewall_lockdown" tests/ .github/ 2>/dev/null | head -5 || true
bash tests/test_reloadfirewall_errexit.sh 2>&1 | tail -3
