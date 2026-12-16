#!/bin/bash
# Fedora 41 is archived: point the guest's repositories at archives.fedoraproject.org.
set -eu
sed -i -e 's|^metalink=|#metalink=|' -e 's|^#baseurl=http://download.example/pub/fedora/linux|baseurl=https://archives.fedoraproject.org/pub/archive/fedora/linux|' /etc/yum.repos.d/fedora*.repo
rpm --import /root/rpms/qubes-4.3.asc
dnf -y -q install rsync cryptsetup file >/dev/null && echo REPOS-OK
