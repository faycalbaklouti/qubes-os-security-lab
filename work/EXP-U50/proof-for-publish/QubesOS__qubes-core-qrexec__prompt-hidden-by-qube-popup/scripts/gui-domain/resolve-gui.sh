#!/bin/bash
# Download what the fedora-44-xfce template lacks for a GUI domain (qubes-vm-guivm, qubes-gui-vnc,
# xfce4-screensaver), resolved against a copy of the template's rpmdb; runs in a Fedora 44 container.
set -euo pipefail
cd /w
rm -f /etc/yum.repos.d/*.repo
cat > /etc/yum.repos.d/u50gui.repo <<EOF
[f44]
name=f44
baseurl=https://dl.fedoraproject.org/pub/fedora/linux/releases/44/Everything/x86_64/os/
gpgcheck=1
gpgkey=file:///w/keys/RPM-GPG-KEY-fedora-44-primary
[f44u]
name=f44u
baseurl=https://dl.fedoraproject.org/pub/fedora/linux/updates/44/Everything/x86_64/
gpgcheck=1
gpgkey=file:///w/keys/RPM-GPG-KEY-fedora-44-primary
[qubesvm]
name=qubesvm
baseurl=https://yum.qubes-os.org/r4.3/current/vm/fc44/
gpgcheck=1
gpgkey=file:///w/keys/RPM-GPG-KEY-qubes-4.3-primary
EOF
rpm --import keys/RPM-GPG-KEY-fedora-44-primary keys/RPM-GPG-KEY-qubes-4.3-primary
rm -rf /tmp/troot && mkdir -p /tmp/troot/usr/lib/sysimage/rpm /tmp/troot/etc
cp -a /w/tpldb/. /tmp/troot/usr/lib/sysimage/rpm/
rpm --root /tmp/troot -q fedora-release-common qubes-core-agent xfwm4
dnf -y -q --installroot=/tmp/troot --releasever=44 --setopt=install_weak_deps=False \
    --setopt=reposdir=/etc/yum.repos.d --setopt=keepcache=True \
    install --downloadonly qubes-vm-guivm qubes-gui-vnc xfce4-screensaver
rm -rf /w/rpms && mkdir -p /w/rpms
find /tmp/troot/var/cache -name '*.rpm' -exec cp {} /w/rpms/ \;
ls /w/rpms | wc -l
rpm -K /w/rpms/*.rpm | grep -v -E 'digests signatures OK$' || echo "all signatures OK"
rpm --root /tmp/troot -U --test /w/rpms/*.rpm && echo "rpm --test OK against the template rpmdb"
du -sh /w/rpms
ls /w/rpms
