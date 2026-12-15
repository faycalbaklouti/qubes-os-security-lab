#!/bin/bash
# Build R4.3's libvirt 10.5.0-3 (Qubes SRPM) plus qubes-core-libvirt's patch
# 0020-libxl-Propagate-reboot-stopped-reason.patch, and python3-libvirt against it,
# so that a 4.3.2 dom0 can run core-admin main's reboot path (VIR_DOMAIN_EVENT_STOPPED_REBOOT).
# Runs inside registry.fedoraproject.org/fedora:41 (the dom0 release); /in = this dir, /out = RPMs.
set -euxo pipefail
cat > /etc/yum.repos.d/qubes-r4.3-host.repo <<'EOF'
[qubes-r4.3-host]
name=Qubes OS R4.3 host packages (current), for xen-devel
baseurl=https://yum.qubes-os.org/r4.3/current/host/fc41
gpgcheck=1
gpgkey=file:///in/qubes-release-4.3-signing-key.asc
EOF
dnf -y -q install rpm-build dnf-plugins-core git-core
rpm -i /in/srpms/libvirt-10.5.0-3.fc41.src.rpm
cp /in/0020-libxl-Propagate-reboot-stopped-reason.patch /root/rpmbuild/SOURCES/
cd /root/rpmbuild/SPECS
sed -i -e 's/^Release: 3%{?dist}/Release: 3.rb1006%{?dist}/' \
       -e '/^Patch0019:/a Patch0020: 0020-libxl-Propagate-reboot-stopped-reason.patch' libvirt.spec
grep -n -E '^Release|^Patch00(19|20)' libvirt.spec
dnf -y -q builddep libvirt.spec
rpmbuild -bb --nocheck libvirt.spec > /out/libvirt-build.log 2>&1 || { tail -50 /out/libvirt-build.log; exit 1; }
tail -3 /out/libvirt-build.log
# python bindings, generated from the patched libvirt-api.xml
dnf -y -q install /root/rpmbuild/RPMS/x86_64/libvirt-devel-10.5.0-3.rb1006.fc41.x86_64.rpm \
                  /root/rpmbuild/RPMS/x86_64/libvirt-libs-10.5.0-3.rb1006.fc41.x86_64.rpm
grep -c 'VIR_DOMAIN_EVENT_STOPPED_REBOOT' /usr/share/libvirt/api/libvirt-api.xml
rpm -i /in/srpms/libvirt-python-10.5.0-3.fc41.src.rpm
sed -i -e 's/^\(Release:[[:space:]]*\)3%{?dist}/\13.rb1006%{?dist}/' libvirt-python.spec
grep -n -E '^Release' libvirt-python.spec
dnf -y -q builddep libvirt-python.spec
rpmbuild -bb --nocheck libvirt-python.spec > /out/libvirt-python-build.log 2>&1 || { tail -50 /out/libvirt-python-build.log; exit 1; }
mkdir -p /out/rpms
cp /root/rpmbuild/RPMS/x86_64/*.rpm /out/rpms/
dnf -y -q install /out/rpms/python3-libvirt-10.5.0-3.rb1006.fc41.x86_64.rpm
python3 -c 'import libvirt; print("VIR_DOMAIN_EVENT_STOPPED_REBOOT =", libvirt.VIR_DOMAIN_EVENT_STOPPED_REBOOT)'
cd /out/rpms && sha256sum *.rpm > SHA256SUMS
echo BUILD-DONE
