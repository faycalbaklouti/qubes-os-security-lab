#!/bin/bash
# Download i3, i3-settings-qubes and awesome with every dependency dom0 lacks (runs in a Fedora 41 container).
set -euo pipefail
cd /w
rm -f /etc/yum.repos.d/*.repo
cat > /etc/yum.repos.d/u50.repo <<EOF
[f41]
name=f41
baseurl=https://dl.fedoraproject.org/pub/archive/fedora/linux/releases/41/Everything/x86_64/os/
gpgcheck=1
gpgkey=file:///w/keys/RPM-GPG-KEY-fedora-41-primary
[f41u]
name=f41u
baseurl=https://dl.fedoraproject.org/pub/archive/fedora/linux/updates/41/Everything/x86_64/
gpgcheck=1
gpgkey=file:///w/keys/RPM-GPG-KEY-fedora-41-primary
[qubes]
name=qubes
baseurl=https://yum.qubes-os.org/r4.3/current/host/fc41/
gpgcheck=1
gpgkey=file:///w/keys/RPM-GPG-KEY-qubes-4.3-primary
EOF
rpm --import keys/RPM-GPG-KEY-fedora-41-primary keys/RPM-GPG-KEY-qubes-4.3-primary
rm -rf /tmp/ir all && mkdir -p /tmp/ir all
dnf -y -q --installroot=/tmp/ir --releasever=41 --setopt=install_weak_deps=False \
    --setopt=reposdir=/etc/yum.repos.d download --resolve --destdir=/w/all \
    i3 i3-settings-qubes awesome >/dev/null
ls all | wc -l
rm -rf need && mkdir need
for f in all/*.rpm; do
  n=$(rpm -qp --qf '%{NAME}' "$f" 2>/dev/null)
  grep -qx "$n" dom0-rpmqa.txt || cp "$f" need/
done
ls need
rpm -K need/*.rpm | grep -v -E 'digests signatures OK$' || echo "all signatures OK"
du -sh need
