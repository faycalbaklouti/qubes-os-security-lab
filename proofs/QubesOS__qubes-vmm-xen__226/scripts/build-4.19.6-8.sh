#!/bin/bash
set -euo pipefail
dnf -y -q install rpm-build dnf-plugins-core > /x/setup.log 2>&1
dnf -y -q builddep /x/stock8/xen.spec >> /x/setup.log 2>&1
rpm -q gcc binutils >> /x/setup.log
for v in stock8 merge8; do
  t=/x/$v/rpmbuild
  mkdir -p $t/SPECS && cp /x/$v/xen.spec $t/SPECS/ && rm -rf $t/SOURCES && cp -a /x/$v/SOURCES $t/SOURCES
  echo "BUILD-START $v $(date -u +%FT%TZ)"
  if rpmbuild -bb --define "_topdir $t" --define "dist .fc41.rcw2$v" --define "_smp_ncpus_max 8" $t/SPECS/xen.spec > /x/$v/rpmbuild.log 2>&1; then echo "BUILD-OK $v $(date -u +%FT%TZ)"; else echo "BUILD-FAIL $v"; tail -40 /x/$v/rpmbuild.log; fi
  (cd $t/RPMS/x86_64 && sha256sum *.rpm) > /x/$v/rpms.sha256 || true
done
echo ALL8-DONE
