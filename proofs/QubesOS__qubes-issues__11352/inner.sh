#!/bin/bash
# runs inside a fedora container; $1 = kind (usbproxy|qvc|cal), $2 = variant dir under /b
set -ex
KIND=$1; V=$2
cd /b/$V
cat > /etc/yum.repos.d/qubes-b2b.repo <<'EOF'
[qubes-vm-r4.3-current]
name=Qubes VM r4.3 current (build deps only)
baseurl=https://yum.qubes-os.org/r4.3/current/vm/fc$releasever
enabled=1
gpgcheck=0
EOF
dnf -y -q install rpm-build make git-core dnf-plugins-core >/dev/null
VER=$(cat tree/version)
case $KIND in
  usbproxy) NAME=qubes-usb-proxy; SPEC=rpm_spec/qubes-usb-proxy-dom0.spec.in ;;
  qvc) NAME=qubes-video-companion; SPEC=rpm_spec/qubes-video-companion.spec.in ;;
  cal) NAME=qubes-core-agent; SPEC=rpm_spec/core-agent.spec.in ;;
esac
sed -e "s/@VERSION@/$VER/g" -e "s/@REL@/1/g" -e "s/@BACKEND_VMM@/xen/g" \
    -e "s/@CHANGELOG@/* Sat Dec 12 2026 lane-b2b <b2b@localhost> - $VER\n- local test build of $(cat REF)/" \
    tree/$SPEC > /tmp/pkg.spec
TAG=${V#*-}
sed -i -E "s/^(Release:[[:space:]]*)1(%\{\?dist\})/\11.b2b.$TAG\2/" /tmp/pkg.spec
grep -E '^Release' /tmp/pkg.spec
rm -rf /tmp/$NAME-$VER; cp -a tree /tmp/$NAME-$VER
tar -C /tmp -czf /tmp/$NAME-$VER.tar.gz $NAME-$VER
mkdir -p ~/rpmbuild/SOURCES; cp /tmp/$NAME-$VER.tar.gz ~/rpmbuild/SOURCES/
dnf -y -q builddep /tmp/pkg.spec >/dev/null
rpmbuild -bb /tmp/pkg.spec --define "_rpmdir /b/$V/rpms" > /b/$V/rpmbuild.log 2>&1 || { tail -40 /b/$V/rpmbuild.log; exit 1; }
find /b/$V/rpms -name '*.rpm' | sort
