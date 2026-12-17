#!/bin/bash
# runs inside a fedora:41 container; $1 = variant dir under /b
set -ex
V=$1
cd /b/$V
cat > /etc/yum.repos.d/qubes-v4.repo <<'EOF'
[qubes-vm-r4.3-current]
name=Qubes VM r4.3 current (build deps only)
baseurl=https://yum.qubes-os.org/r4.3/current/vm/fc$releasever
enabled=1
gpgcheck=0
EOF
dnf -y -q install rpm-build make git-core dnf-plugins-core >/dev/null
VER=$(cat tree/version)
NAME=qubes-usb-proxy
sed -e "s/@VERSION@/$VER/g" -e "s/@REL@/1/g" -e "s/@BACKEND_VMM@/xen/g" \
    -e "s/@CHANGELOG@/* Thu Dec 17 2026 lane-v4 <v4@localhost> - $VER\n- local test build of $(cat REF)/" \
    tree/rpm_spec/qubes-usb-proxy-dom0.spec.in > /tmp/pkg.spec
REL=${V/-/.}
sed -i -E "s/^(Release:[[:space:]]*)1(%\{\?dist\})/\11.$REL\2/" /tmp/pkg.spec
grep -E '^(Name|Version|Release)' /tmp/pkg.spec
rm -rf /tmp/$NAME-$VER; cp -a tree /tmp/$NAME-$VER
tar -C /tmp -czf /tmp/$NAME-$VER.tar.gz $NAME-$VER
mkdir -p ~/rpmbuild/SOURCES; cp /tmp/$NAME-$VER.tar.gz ~/rpmbuild/SOURCES/
dnf -y -q builddep /tmp/pkg.spec >/dev/null
rpmbuild -bb /tmp/pkg.spec --define "_rpmdir /b/$V/rpms" > /b/$V/rpmbuild.log 2>&1 || { tail -40 /b/$V/rpmbuild.log; exit 1; }
find /b/$V/rpms -name '*.rpm' | sort
