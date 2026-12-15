#!/bin/bash
# RESUBMIT-CODE-core-admin-linux: build qubes-core-dom0-linux RPMs for the #254 revision (r3new) and for #250's
# first commit (cal250c1) with the recipe of the earlier proofs (rpmb.sh in the l2e-f41 image), then record the
# hashes of the changed files. Run on the build host.
set -euo pipefail
L=$(cd "$(dirname "$0")" && pwd)
cd "$L"
mkdir -p logs rpms build src
cp rpmb.sh build/rpmb.sh
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rm -rf src/qubes-core-admin-linux
git init -q src/qubes-core-admin-linux
git -C src/qubes-core-admin-linux fetch -q "$L/refs.bundle" 'refs/heads/*:refs/heads/*'
for b in rc-new254 rc-c250 rc-main rc-base254; do
    echo "$b=$(git -C src/qubes-core-admin-linux rev-parse $b) tree $(git -C src/qubes-core-admin-linux rev-parse $b^{tree})"
done
run() { podman run --rm -v "$L":/w:Z localhost/l2e-f41 bash /w/build/rpmb.sh "$@" > "$L/logs/podman-$5.log" 2>&1 || { echo "FAIL $5"; tail -20 "$L/logs/podman-$5.log"; }; }
rm -f rpms/BUILT.txt
run qubes-core-admin-linux rc-new254 rpm_spec/core-dom0-linux.spec.in qubes-core-dom0-linux r3new &
run qubes-core-admin-linux rc-c250 rpm_spec/core-dom0-linux.spec.in qubes-core-dom0-linux cal250c1 &
wait
cat rpms/BUILT.txt
podman run --rm -v "$L":/w:Z localhost/l2e-f41 bash -c '
    d=/w/x-r3new; rm -rf $d; mkdir -p $d
    (cd $d && rpm2cpio /w/rpms/r3new/qubes-core-dom0-linux-4*.r3new.fc41.x86_64.rpm | cpio -id --quiet)
    for f in usr/bin/qubes-dom0-update usr/libexec/qubes/qubes-receive-updates usr/lib/qubes/qubes-export-repo-keys; do
        echo "r3new rpm $(sha256sum $d/$f | cut -c1-16)  $f"
    done
    d=/w/vmupd-cal250c1; rm -rf $d; mkdir -p $d
    (cd $d && rpm2cpio /w/rpms/cal250c1/qubes-core-dom0-linux-4*.cal250c1.fc41.x86_64.rpm | cpio -id --quiet)
    echo "cal250c1 vmupdate files sha: $(cd $d && find . -path "*site-packages/vmupdate*" -name "*.py" | sort | xargs cat | sha256sum | cut -c1-16)"
    echo "cal250c1 qube_connection.py $(sha256sum $(find $d -path "*site-packages/vmupdate/qube_connection.py") | cut -c1-16)"
    sha256sum /w/rpms/*/qubes-core-dom0-linux-4*.x86_64.rpm /w/rpms/*/qubes-core-dom0-linux-kernel-install-4*.x86_64.rpm | sed "s|/w/rpms/||"
'
cd src/qubes-core-admin-linux
for f in dom0-updates/qubes-dom0-update dom0-updates/qubes-receive-updates dom0-updates/qubes-export-repo-keys; do
    echo "git rc-new254 $(git show rc-new254:$f | sha256sum | cut -c1-16)  $f"
done
echo "git rc-c250 vmupdate/qube_connection.py $(git show rc-c250:vmupdate/qube_connection.py | sha256sum | cut -c1-16)"
echo "done $(date -u +%FT%TZ)"
