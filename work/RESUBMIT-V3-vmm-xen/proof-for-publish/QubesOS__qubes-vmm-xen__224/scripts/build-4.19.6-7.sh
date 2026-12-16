#!/bin/bash
set -euo pipefail
dnf -y -q install rpm-build dnf-plugins-core > /x/out/setup.log 2>&1
rpm -i /x/xen-4.19.6-7.fc41.src.rpm
dnf -y -q builddep /root/rpmbuild/SPECS/xen.spec >> /x/out/setup.log 2>&1
rpm -q gcc binutils >> /x/out/setup.log
for v in stock rev226 rev224; do
  t=/x/out/$v/rpmbuild
  mkdir -p $t
  rpm -i --define "_topdir $t" /x/xen-4.19.6-7.fc41.src.rpm
  case $v in
    rev226) cp /x/patches/1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch $t/SOURCES/ ;;
    rev224) cp /x/patches/0640-tools-libs-vchan-initialize-the-structure-before-err.patch $t/SOURCES/
            sed -i '/^Patch0632: /a Patch0640: 0640-tools-libs-vchan-initialize-the-structure-before-err.patch' $t/SPECS/xen.spec ;;
  esac
  grep -n -E '^Patch(0632|0640|1011):' $t/SPECS/xen.spec > /x/out/$v/spec-patch-lines.txt
  (cd $t/SOURCES && sha256sum *.patch config) > /x/out/$v/sources.sha256
  echo "BUILD-START $v $(date -u +%FT%TZ)"
  if rpmbuild -bb --define "_topdir $t" --define "dist .fc41.rcw2$v" --define "_smp_ncpus_max 8" $t/SPECS/xen.spec > /x/out/$v/rpmbuild.log 2>&1; then echo "BUILD-OK $v $(date -u +%FT%TZ)"; else echo "BUILD-FAIL $v"; tail -40 /x/out/$v/rpmbuild.log; fi
  (cd $t/RPMS/x86_64 && sha256sum *.rpm) > /x/out/$v/rpms.sha256 || true
done
echo ALL-DONE
