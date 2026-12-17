#!/bin/bash
set -u
cd /w
rpm --import keys/qubes-master-signing-key.asc keys/qubes-release-4.3-signing-key.asc
rpm -K rpms/kernel-modules-6.18.66-2.qubes.fc41.x86_64.rpm
dnf -q -y install yajl libnl3 lzo libzstd xz-libs bzip2-libs systemd-libs libuuid zlib-ng-compat ncurses-libs json-c gnutls libgcrypt libcap >/dev/null 2>&1 || echo "dnf partial"
for v in 4.19.6-7 4.19.6-9 4.22.0-1.18; do
  R=/w/root-$v; O=/w/libs-$v; rm -rf $O; mkdir -p $O
  for b in $R/usr/sbin/xl $R/usr/sbin/xenstored $R/usr/sbin/xenconsoled $R/usr/lib/xen/bin/xen-init-dom0 $R/usr/bin/xenstore-ls $R/usr/bin/xenstore-read; do
    [ -e "$b" ] || { echo "no $b"; continue; }
    LD_LIBRARY_PATH=$R/usr/lib64 ldd $b | awk '/=>/ {print $3} /ld-linux/ {print $1}'
  done | sort -u > $O/list.txt
  grep -c . $O/list.txt; grep -v "^/" $O/list.txt | head
  while read f; do [ -n "$f" ] && [ -e "$f" ] && cp -L "$f" $O/; done < $O/list.txt
  echo "$v: $(ls $O | wc -l) libs"; LD_LIBRARY_PATH=$R/usr/lib64 ldd $R/usr/sbin/xl | grep "not found"
done
