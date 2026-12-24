#!/bin/bash
set -uo pipefail
cd /x
dnf -y -q install rpm-build dnf-plugins-core gcc cpio > /x/setup.log 2>&1 || { echo SETUP-FAIL; tail -20 /x/setup.log; exit 1; }
dnf -y -q builddep /x/fold/xen.spec >> /x/setup.log 2>&1 || { echo BUILDDEP-FAIL; tail -20 /x/setup.log; exit 1; }
rpm -q gcc binutils glibc | tee /x/toolchain.txt
for v in main fold; do
    t=/x/$v/rpmbuild
    rm -rf "$t"
    mkdir -p "$t/SPECS"
    cp "/x/$v/xen.spec" "$t/SPECS/"
    cp -a "/x/$v/SOURCES" "$t/SOURCES"
    echo "BUILD-START $v $(date -u +%FT%TZ)"
    if rpmbuild -bb --define "_topdir $t" --define "dist .fc41.$v" "$t/SPECS/xen.spec" > "/x/$v/rpmbuild.log" 2>&1; then
        echo "BUILD-OK $v $(date -u +%FT%TZ)"
    else
        echo "BUILD-FAIL $v"
        tail -40 "/x/$v/rpmbuild.log"
        exit 1
    fi
    (cd "$t/RPMS/x86_64" && sha256sum *.rpm) > "/x/$v/rpms.sha256"
    grep -n -A1 'rpmuncompress.*0602-libvchan' "/x/$v/rpmbuild.log" > "/x/$v/patch-0602-lines.txt"
    rm -rf "/x/$v/root"
    mkdir -p "/x/$v/root"
    for r in "$t"/RPMS/x86_64/xen-libs-4*.rpm "$t"/RPMS/x86_64/xen-devel-4*.rpm; do
        (cd "/x/$v/root" && rpm2cpio "$r" | cpio -idm --quiet)
    done
done
echo BUILDS-DONE
bash /x/run-packaged.sh 2>&1 | tee /x/packaged-test.txt
echo ALL-DONE
