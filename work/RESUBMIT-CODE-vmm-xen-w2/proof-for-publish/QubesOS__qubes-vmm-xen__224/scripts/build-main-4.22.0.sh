#!/bin/bash
set -euo pipefail
dnf -y -q install rpm-build dnf-plugins-core > /x/setup.log 2>&1
t=/x/rpmbuild
mkdir -p $t/SPECS && cp /x/xen.spec $t/SPECS/ && rm -rf $t/SOURCES && cp -a /x/SOURCES $t/SOURCES
dnf -y -q builddep $t/SPECS/xen.spec >> /x/setup.log 2>&1
rpm -q gcc binutils >> /x/setup.log
echo "BUILD-START main224 $(date -u +%FT%TZ)"
if rpmbuild -bb --define "_topdir $t" --define "dist .fc41.rcw2main224" --define "_smp_ncpus_max 8" $t/SPECS/xen.spec > /x/rpmbuild.log 2>&1; then echo "BUILD-OK main224 $(date -u +%FT%TZ)"; else echo "BUILD-FAIL main224"; tail -40 /x/rpmbuild.log; fi
(cd $t/RPMS/x86_64 && sha256sum *.rpm) > /x/rpms.sha256 || true
grep -n '0630-tools-libs-vchan' /x/rpmbuild.log | head -3
echo MAIN-DONE
