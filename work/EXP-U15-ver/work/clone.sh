#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U15-ver
mkdir -p $V/src && cd $V/src
for r in Whonix/whonix-firewall Kicksecure/security-misc Whonix/uwt Whonix/qubes-whonix Kicksecure/helper-scripts; do
  n=${r#*/}
  if [ ! -d $n/.git ]; then git clone -q https://github.com/$r.git $n || echo "CLONE_FAIL $r"; fi
  ( cd $n && echo "== $r HEAD=$(git rev-parse HEAD) $(git log -1 --format='%cI %s' | cut -c1-100)" && git tag --sort=-creatordate | head -5 | tr '\n' ' ' && echo )
done
du -sh $V/src
hostname; cat /proc/sys/kernel/random/boot_id
