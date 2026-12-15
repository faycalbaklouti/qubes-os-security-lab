#!/bin/bash
W=/srv/qubes-lab/runs/EXP-U14-ver
cd $W
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
for r in qubes-manager qubes-desktop-linux-manager; do
  [ -d src/$r ] || git clone -q https://github.com/QubesOS/$r src/$r
  git -C src/$r fetch -q origin
  echo "$r main=$(git -C src/$r rev-parse origin/main) release4.3=$(git -C src/$r rev-parse origin/release4.3)"
done
nice -n 10 podman build -q -t localhost/exp-u14-ver:41 ctr
echo "IMAGE_BUILD_EXIT $? $(date -u +%FT%TZ)"
