#!/bin/bash
# usage: build-notif.sh <ref> <tag>  -> fc44 RPMs of qubes-notification (agent/daemon) in rpms/<tag>
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-notification-proxy/build; REF=$1; TAG=$2
cd $L/qubes-notification-proxy
VER=$(git show $REF:version)
W=$L/work/$TAG; rm -rf $W; mkdir -p $W/SOURCES $W/SPECS $L/rpms/$TAG
mkdir -p $W/qdeps; cp /srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/build/f44deps/qubes-utils-*.rpm $W/qdeps/
git archive --prefix=notification-emitter/ -o $W/SOURCES/notification-emitter.tar.gz $REF
git show $REF:rust-notification-emitter.spec.in | sed -e "s/@VERSION@/$VER/" -e "s/^Release:.*/Release:\t1.$TAG%{?dist}/" -e "s/@CHANGELOG@//" -e "/^BuildRequires:  qubes-utils-devel/d" > $W/SPECS/x.spec
echo "$REF $(git rev-parse $REF)" > $L/rpms/$TAG/SOURCE_COMMIT
cat > $W/inner.sh <<'IN'
set -e
dnf -y -q install rpm-build rust-packaging systemd-rpm-macros >/dev/null 2>&1
dnf -y -q install /root/rpmbuild/qdeps/*.rpm >/dev/null 2>&1; rpm -q qubes-utils-devel qubes-utils-libs
rpmbuild -br -D "dist .fc44" /root/rpmbuild/SPECS/x.spec >/dev/null 2>&1 || true
dnf -y -q builddep /root/rpmbuild/SRPMS/*.buildreqs.nosrc.rpm >/dev/null 2>&1
for d in /usr/share/cargo/registry/*/; do
  if [ ! -e "$d/README.md" ] && grep -qs 'include_str!("../README.md")' "$d"src/*.rs; then echo "workaround: Fedora 44 crate package lacks ${d}README.md used by include_str!; created empty"; touch "$d/README.md"; fi
done
rpm -q rust cargo rust-zbus-devel 2>/dev/null || true
rpmbuild -bb -D "dist .fc44" /root/rpmbuild/SPECS/x.spec
IN
podman run --rm -v $W:/root/rpmbuild:Z registry.fedoraproject.org/fedora:44 bash /root/rpmbuild/inner.sh > $L/rpms/$TAG/build.log 2>&1 || { tail -30 $L/rpms/$TAG/build.log; exit 1; }
find $W/RPMS -name "*.rpm" -exec cp {} $L/rpms/$TAG/ \;
rm -rf $W; ls $L/rpms/$TAG
