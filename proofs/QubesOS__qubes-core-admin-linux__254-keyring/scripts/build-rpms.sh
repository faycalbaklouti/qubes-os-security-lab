#!/bin/bash
# R1-254-REWORK: build qubes-core-dom0-linux RPMs from main, from bd41250 (R1's held revision) and from the
# rework, with the same container recipe as R1 (rpmb.sh, image localhost/l2e-f41)
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/R1-254-REWORK
mkdir -p $L/logs $L/rpms
cp /srv/qubes-lab/runs/completion-20261212/R1/build/rpmb.sh $L/build/rpmb.sh
cd $L/src/qubes-core-admin-linux
git branch -f r2-main origin/main
git branch -f r2-bd41250 r1-keyring-bd41250
git branch -f r2-v2 r1-keyring-v2
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
for b in r2-main r2-bd41250 r2-v2; do echo "$b=$(git rev-parse $b)"; done
run(){ podman run --rm -v $L:/w localhost/l2e-f41 bash /w/build/rpmb.sh "$@" > $L/logs/podman-$5.log 2>&1 || { echo "FAIL $5"; tail -20 $L/logs/podman-$5.log; }; }
run qubes-core-admin-linux r2-main rpm_spec/core-dom0-linux.spec.in qubes-core-dom0-linux r2main &
run qubes-core-admin-linux r2-bd41250 rpm_spec/core-dom0-linux.spec.in qubes-core-dom0-linux r2bd &
run qubes-core-admin-linux r2-v2 rpm_spec/core-dom0-linux.spec.in qubes-core-dom0-linux r2v2 &
wait
cat $L/rpms/BUILT.txt
ls -la $L/rpms/r2main $L/rpms/r2bd $L/rpms/r2v2
for t in r2main r2bd r2v2; do
    d=$(mktemp -d); (cd $d && rpm2cpio $L/rpms/$t/qubes-core-dom0-linux-4*.$t.fc41.x86_64.rpm | cpio -id --quiet ./usr/bin/qubes-dom0-update ./usr/libexec/qubes/qubes-receive-updates ./usr/lib/qubes/qubes-export-repo-keys 2>/dev/null
    sha256sum usr/bin/qubes-dom0-update usr/libexec/qubes/qubes-receive-updates usr/lib/qubes/qubes-export-repo-keys 2>/dev/null | sed "s|^|$t |"); rm -rf $d
done
for b in r2-main r2-bd41250 r2-v2; do git show $b:dom0-updates/qubes-dom0-update | sha256sum | sed "s|-$|git $b:dom0-updates/qubes-dom0-update|"; done
git show r2-v2:dom0-updates/qubes-export-repo-keys | sha256sum | sed "s|-$|git r2-v2:dom0-updates/qubes-export-repo-keys|"
