#!/bin/bash
# Runs inside fedora:41: builds xen-4.19.6-7.fc41 as shipped, with and without the libxl patch.
set -euo pipefail
cd /x
dnf -y -q install rpm-build dnf-plugins-core gcc > out-setup.log 2>&1
rpm --import /x/qubes-4.3.asc
rpm -K xen-4.19.6-7.fc41.src.rpm | tee out-rpmK.txt
rpm -i xen-4.19.6-7.fc41.src.rpm
dnf -y -q builddep /root/rpmbuild/SPECS/xen.spec >> out-setup.log 2>&1
rpm -q gcc binutils | tee -a out-setup.log
for v in fix; do
  t=/x/$v/rpmbuild
  mkdir -p $t
  rpm -i --define "_topdir $t" xen-4.19.6-7.fc41.src.rpm
  if [ $v = fix ]; then
    cp /x/0633-libxl-add-and-remove-the-stubdomain-s-vif-on-NIC-hot.patch $t/SOURCES/
    sed -i '/^Patch0632: /a Patch0633: 0633-libxl-add-and-remove-the-stubdomain-s-vif-on-NIC-hot.patch' $t/SPECS/xen.spec
  fi
  grep -n -E '^Patch(0632|0633):' $t/SPECS/xen.spec > /x/$v/spec-patch-lines.txt
  echo "BUILD-START $v $(date -u +%FT%TZ)"
  if rpmbuild -bb --define "_topdir $t" --define "dist .fc41.$v" --define "_smp_ncpus_max 6" $t/SPECS/xen.spec > /x/$v/rpmbuild.log 2>&1; then
    echo "BUILD-OK $v $(date -u +%FT%TZ)"
  else
    echo "BUILD-FAIL $v"; tail -60 /x/$v/rpmbuild.log
  fi
  (cd $t/RPMS/x86_64 && sha256sum *.rpm) > /x/$v/rpms.sha256 || true
done
echo ALL-DONE
