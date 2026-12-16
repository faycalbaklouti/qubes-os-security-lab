#!/bin/bash
set -u
cd /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work
G="-c user.name=check -c user.email=check@invalid"
mk() { # repo name base
  local repo=$1 name=$2 base=$3
  rm -rf t/$name; git -C $repo worktree prune
  git -C $repo worktree add -q --detach /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/t/$name $base || { echo "WT FAIL $name"; return 1; }
}
mrg() { # repo name ref
  mk $1 $2 origin/main && git -C /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/t/$2 $G merge -q --no-edit --no-ff $3 >/dev/null 2>&1 && echo "$2: merged $3 -> tree $(git -C /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/t/$2 rev-parse --short=12 HEAD^{tree})" || echo "$2: MERGE FAIL"
}
amp() { # repo name patch
  mk $1 $2 origin/main && git -C /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/t/$2 $G am -q --3way /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/$3 >/dev/null 2>&1 && echo "$2: applied $3 -> tree $(git -C /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/t/$2 rev-parse --short=12 HEAD^{tree})" || echo "$2: AM FAIL"
}
mkdir -p t
mk qubes-manager qm-main origin/main && echo "qm-main: $(git -C t/qm-main rev-parse --short=12 HEAD)"
mk qubes-manager qm-base 55a87fe7ae5d && echo "qm-base: $(git -C t/qm-base rev-parse --short=12 HEAD)"
mrg qubes-manager qm-484 refs/pr/484
mrg qubes-manager qm-488 refs/held488/fix/escape-rich-text-qube-strings
mk qubes-desktop-linux-manager dlm-main origin/main && echo "dlm-main: $(git -C t/dlm-main rev-parse --short=12 HEAD)"
mk qubes-desktop-linux-manager dlm-base 364dc8a94d3d && echo "dlm-base: $(git -C t/dlm-base rev-parse --short=12 HEAD)"
for n in 363 365 366 368; do mrg qubes-desktop-linux-manager dlm-$n refs/pr/$n; done
amp qubes-desktop-linux-manager dlm-8753 held/8753.patch
amp qubes-desktop-linux-manager dlm-10896 held/10896.patch
mk qubes-app-linux-pdf-converter pdf-main origin/main && echo "pdf-main: $(git -C t/pdf-main rev-parse --short=12 HEAD)"
amp qubes-app-linux-pdf-converter pdf-u12 held/pdf-output-symlink.patch
ls t
