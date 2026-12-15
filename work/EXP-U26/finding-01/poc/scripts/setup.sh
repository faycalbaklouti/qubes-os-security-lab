#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26
mkdir -p $W/src $W/logs
cd $W/src
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)" | tee $W/logs/00-setup-host.txt
clone() { # url branch dir
  if [ ! -d "$3/.git" ]; then git clone -q --depth 1 --single-branch -b "$2" "$1" "$3" 2>&1 | tail -2; fi
  echo "$3 $(git -C $3 log -1 --format='%H %cI %s')"
}
X=https://xenbits.xen.org/git-http/xen.git
clone $X staging xen-staging || clone https://github.com/xen-project/xen staging xen-staging
clone $X stable-4.19 xen-stable-4.19 || clone https://github.com/xen-project/xen stable-4.19 xen-stable-4.19
clone $X RELEASE-4.19.6 xen-4.19.6
clone https://github.com/QubesOS/qubes-vmm-xen release4.3 qubes-vmm-xen-r43
clone https://github.com/QubesOS/qubes-vmm-xen main qubes-vmm-xen-main
