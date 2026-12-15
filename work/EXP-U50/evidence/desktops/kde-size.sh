#!/bin/bash
# Count what installing KDE on X11 would add to perf2bm's dom0, using a copy of its rpmdb as the install root.
set -uo pipefail
cd /w
rm -f /etc/yum.repos.d/*.repo
cp /w/u50.repo /etc/yum.repos.d/u50.repo
rpm --import keys/RPM-GPG-KEY-fedora-41-primary keys/RPM-GPG-KEY-qubes-4.3-primary
rm -rf /tmp/kroot && mkdir -p /tmp/kroot/var/lib/rpm /tmp/kroot/usr/lib/sysimage/rpm /tmp/kroot/etc
cp -a /w/dom0db/. /tmp/kroot/var/lib/rpm/
cp -a /w/dom0db/. /tmp/kroot/usr/lib/sysimage/rpm/
rpm --root /tmp/kroot -q xorg-x11-server-Xorg qubes-gui-daemon xfwm4
dnf -y --installroot=/tmp/kroot --releasever=41 --setopt=install_weak_deps=False \
    --setopt=reposdir=/etc/yum.repos.d install --assumeno kde-settings-qubes kwin-x11 plasma-workspace-x11 2>&1 | tail -25
