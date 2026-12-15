#!/bin/bash
# Scratch clones for UPSTREAM-DELTA-REVIEW-20261214 (aws2). Never touches /srv/qubes-lab/repos on aws.
set -u
W=/srv/qubes-lab/runs/UPSTREAM-DELTA-REVIEW-20261214
mkdir -p $W/repos $W/wt $W/logs $W/scripts
echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
cd $W/repos
clone() { # owner/repo
  local n=${1#*/}
  if [ ! -d "$n/.git" ]; then git clone -q "https://github.com/$1.git" "$n" || { echo "CLONE-FAIL $1"; return 1; }; fi
  (cd "$n" && git fetch -q --prune origin && echo "$n default tip: $(git rev-parse --short=12 origin/HEAD) $(git log -1 --format=%cI origin/HEAD)")
}
clone QubesOS/qubes-core-admin
clone QubesOS/qubes-core-vchan-xen
clone QubesOS/qubes-desktop-linux-manager
clone QubesOS/qubes-core-qrexec
clone QubesOS/qubes-linux-utils
clone mirage/qubes-mirage-firewall
prs() { # repo numbers...
  local n=$1; shift
  for p in "$@"; do (cd "$n" && git fetch -q origin "+pull/$p/head:refs/remotes/pr/$p" && echo "$n pr/$p $(git rev-parse --short=10 pr/$p)") || echo "PR-FETCH-FAIL $n $p"; done
}
prs qubes-core-admin 997 999 1000 1006 1007 1010 1011 1014 1015 1016 1017 1018 1019 1021 1022 1023 1024 1025 1026 1029
prs qubes-core-vchan-xen 49 48
prs qubes-desktop-linux-manager 363 365 366 368
echo SETUP-DONE
