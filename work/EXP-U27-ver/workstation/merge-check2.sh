#!/bin/bash
# EXP-U27-ver: is the conflict with qubes-core-agent-linux#462 caused by the finding-02 commit or already there against main?
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver; W=$V/tmp-merge; L=$V/logs/open-pr-merge-check.log
rm -rf $W; mkdir -p $W
{
echo
echo "== $(date -u +%FT%TZ) closer look at the conflicts"
git clone -q --no-checkout --shared /srv/qubes-lab/repos/qubes-core-agent-linux $W/a; cd $W/a
git remote add gh https://github.com/QubesOS/qubes-core-agent-linux.git
git fetch -q $V/finding-02/patch/qubes-core-agent-linux-forwarding-waits-for-firewall.bundle u27v-f2-final:mine
git fetch -q gh pull/462/head:pr462
MAIN=$(git rev-parse mine~1)
echo "agent #462 against main $MAIN without the commit: $(git merge-tree --write-tree --name-only $MAIN pr462 > $W/o.txt 2>&1 && echo clean || echo CONFLICT in: $(sed -n '2,8p' $W/o.txt | grep -v '^$' | tr '\n' ' '))"
echo "what #462 changes in vm-systemd/network-proxy-setup.sh (against its merge base $(git merge-base $MAIN pr462 | cut -c1-8)):"
git diff $(git merge-base $MAIN pr462) pr462 -- vm-systemd/network-proxy-setup.sh | cut -c1-140
cd $V
git clone -q --no-checkout --shared /srv/qubes-lab/repos/qubes-core-admin $W/c; cd $W/c
git remote add gh https://github.com/QubesOS/qubes-core-admin.git
git fetch -q $V/finding-01/patch/qubes-core-admin-expire-on-resume.bundle f1-main:mine
MAIN=$(git rev-parse mine~1)
for n in 939 970 871; do
  git fetch -q gh pull/$n/head:pr$n
  echo "core-admin #$n against main $MAIN without the commit: $(git merge-tree --write-tree --name-only $MAIN pr$n > $W/o.txt 2>&1 && echo clean || echo CONFLICT in: $(sed -n '2,12p' $W/o.txt | grep -v '^$' | grep -v 'Auto-merging\|CONFLICT' | tr '\n' ' '))"
  echo "   same files conflict with the commit: $(git merge-tree --write-tree --name-only mine pr$n 2>&1 | sed -n '2,12p' | grep -v '^$' | grep -v 'Auto-merging\|CONFLICT' | tr '\n' ' ')"
done
cd $V; rm -rf $W
echo "== done $(date -u +%FT%TZ)"
} >> $L 2>&1
