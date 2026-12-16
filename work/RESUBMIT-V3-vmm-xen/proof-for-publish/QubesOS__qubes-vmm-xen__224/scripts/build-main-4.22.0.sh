#!/bin/bash
# Runs inside fedora:41: builds main (Xen 4.22.0) of the PR branch from its rendered xen.spec.in.
set -euo pipefail
dnf -y -q install rpm-build dnf-plugins-core > /x/setup.log 2>&1
t=/x/rpmbuild
mkdir -p $t/SPECS && cp /x/xen.spec $t/SPECS/ && rm -rf $t/SOURCES && cp -a /x/SOURCES $t/SOURCES
dnf -y -q builddep $t/SPECS/xen.spec >> /x/setup.log 2>&1
echo "BUILD-START main $(date -u +%FT%TZ)"
if rpmbuild -bb --define "_topdir $t" --define "dist .fc41.rv3main224" --define "_smp_ncpus_max 6" $t/SPECS/xen.spec > /x/rpmbuild.log 2>&1; then echo "BUILD-OK main $(date -u +%FT%TZ)"; else echo "BUILD-FAIL main"; tail -40 /x/rpmbuild.log; fi
(cd $t/RPMS/x86_64 && sha256sum *.rpm) > /x/rpms.sha256 || true
echo MAIN-DONE
