#!/bin/bash
set -euo pipefail
cd /w
rpm --import keys/RPM-GPG-KEY-fedora-44-primary keys/RPM-GPG-KEY-qubes-4.3-primary
rm -f rpms/qubes-gui-daemon-4.3.18-1.fc44.x86_64.rpm rpms/qubes-gui-daemon-selinux-4.3.18-1.fc44.x86_64.rpm
for p in qubes-gui-daemon-4.3.20-1.fc44.x86_64.rpm qubes-gui-daemon-selinux-4.3.20-1.fc44.x86_64.rpm; do
  curl -sSf -o rpms/$p https://yum.qubes-os.org/r4.3/security-testing/vm/fc44/rpm/$p
done
rm -rf /tmp/troot && mkdir -p /tmp/troot/usr/lib/sysimage/rpm
cp -a /w/tpldb/. /tmp/troot/usr/lib/sysimage/rpm/
rpm -K rpms/*.rpm | grep -v -E 'digests signatures OK$' || echo "all signatures OK"
rpm --root /tmp/troot -U --test rpms/*.rpm && echo "rpm --test OK against the template rpmdb"
ls rpms | wc -l
sha256sum rpms/qubes-gui-daemon-*.rpm
