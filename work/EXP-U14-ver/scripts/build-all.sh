#!/bin/bash
W=/srv/qubes-lab/runs/EXP-U14-ver; cd $W
R="nice -n 10 podman run --rm -v $W:/w:Z localhost/exp-u14-ver:41"
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
$R /w/rpm-build.sh qubes-desktop-linux-manager u14ver/r43 1.0.u14fix
$R /w/rpm-build.sh qubes-manager u14ver/r43 1.0.u14fix
$R /w/rpm-build.sh qubes-desktop-linux-manager u14ver/lane 1.0.u14lane
$R /w/rpm-build.sh qubes-desktop-linux-manager v4.3.24 1.0.u14old
ls -la rpms/; sha256sum rpms/*.noarch.rpm
echo "RPM_BUILDS_DONE $(date -u +%FT%TZ)"
