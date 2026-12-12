#!/bin/bash
set -euxo pipefail
sed -e s/current/current-testing/g -e s/qubes-current/qubes-ct/ /etc/yum.repos.d/qubes.repo > /etc/yum.repos.d/qct.repo
rpm -i /x/xen-4.19.6-7.fc41.src.rpm
cp /x/0640-tools-libs-vchan-initialize-the-structure-before-err.patch /root/rpmbuild/SOURCES/
cd /root/rpmbuild/SPECS
sed -i "/^Patch0632: /a Patch0640: 0640-tools-libs-vchan-initialize-the-structure-before-err.patch" xen.spec
grep -n "^Patch064" xen.spec
dnf -y -q builddep xen.spec > /x/out/builddep.log 2>&1
rpmbuild -ba --define "dist .fc41.l3pr224" --define "_smp_ncpus_max 6" xen.spec > /x/out/rpmbuild.log 2>&1
grep -n "0640-tools-libs-vchan" /x/out/rpmbuild.log | head -3
cp /root/rpmbuild/RPMS/x86_64/xen-libs-4*.rpm /root/rpmbuild/SRPMS/*.rpm /x/out/
cd /x/out && sha256sum *.rpm
