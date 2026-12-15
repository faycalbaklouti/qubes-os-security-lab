#!/bin/bash
W=/srv/qubes-lab/runs/EXP-U14-ver; cd $W
R="nice -n 10 podman run --rm -v $W:/w:Z localhost/exp-u14-ver:41"
rm -f rpms/qubes-desktop-linux-manager-4.3.26-1.0.u14fix.fc41.noarch.rpm
$R /w/rpm-build.sh qubes-desktop-linux-manager u14ver/r43 1.0.u14fix 2>&1 | grep -v "^warning\|^$\|\*\*\*\|^ " | tail -4
sha256sum rpms/*.noarch.rpm
echo "REBUILD_DONE $(date -u +%FT%TZ)"
./unit-all.sh
