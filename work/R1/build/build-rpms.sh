#!/bin/bash
# R1: build qubes-core-dom0-linux RPMs for main (control) and the revision, with L2's container recipe
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/R1
mkdir -p $L/logs $L/rpms
cp -n /srv/qubes-lab/runs/completion-20261212/L2-e2e-gui/build/rpmb.sh $L/build/rpmb.sh
cd $L/src/qubes-core-admin-linux
git branch -f r1-main origin/main
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
echo "r1-main=$(git rev-parse r1-main) r1-keyring=$(git rev-parse r1-keyring)"
run(){ podman run --rm -v $L:/w localhost/l2e-f41 bash /w/build/rpmb.sh "$@" > $L/logs/podman-$5.log 2>&1 || { echo "FAIL $5"; tail -20 $L/logs/podman-$5.log; }; }
run qubes-core-admin-linux r1-main rpm_spec/core-dom0-linux.spec.in qubes-core-dom0-linux r1main &
run qubes-core-admin-linux r1-keyring rpm_spec/core-dom0-linux.spec.in qubes-core-dom0-linux r1key &
wait
cat $L/rpms/BUILT.txt
ls -la $L/rpms/r1main $L/rpms/r1key
for t in r1main r1key; do rpm2cpio $L/rpms/$t/qubes-core-dom0-linux-4*.$t.fc41.x86_64.rpm 2>/dev/null | (cd $(mktemp -d) && cpio -id --quiet ./usr/bin/qubes-dom0-update ./usr/libexec/qubes/qubes-receive-updates 2>/dev/null; sha256sum usr/bin/qubes-dom0-update usr/libexec/qubes/qubes-receive-updates | sed "s|^|$t |"); done
sha256sum dom0-updates/qubes-dom0-update dom0-updates/qubes-receive-updates | sed "s|^|tree(r1-keyring) |"
