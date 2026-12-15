#!/bin/bash
# r44-audit: check the OpenPGP signature of every RPM on the devel ISO against keys from qubes-secpack 808dbca and qubes-qubes-release f5da609
set -u
I=/srv/e2e/r44/iso/Qubes-devel.202612061907-x86_64.iso
M=/mnt/r44iso; K=/srv/e2e/r44/iso/keys; DB=$(mktemp -d /srv/e2e/r44/rpmdb.XXXX)
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
sudo mkdir -p $M; mountpoint -q $M || sudo mount -o loop,ro $I $M
rpm --dbpath $DB --initdb
for k in qubes-release-devel.asc qubes-devel-template-keys.asc RPM-GPG-KEY-fedora-41-primary RPM-GPG-KEY-qubes-devel-templates-community; do rpmkeys --dbpath $DB --import $K/$k && echo "imported $k"; done
rpm --dbpath $DB -q gpg-pubkey --qf '%{version}-%{release} %{summary}\n'
find $M -name '*.rpm' | sort > /srv/e2e/r44/logs/iso-rpm-list.txt
echo "rpms: $(wc -l < /srv/e2e/r44/logs/iso-rpm-list.txt)"
n=0; bad=0
while read -r f; do
  out=$(rpmkeys --dbpath $DB --checksig -v "$f" 2>&1)
  if echo "$out" | tail -n +2 | grep -qE 'NOT OK|NOKEY|BAD|MISSING'; then bad=$((bad+1)); echo "FAIL $f"; echo "$out" | sed 's/^/    /'; fi
  echo "$out" | grep -oE 'key ID [0-9a-f]+: OK' | head -1 | sed "s|^|$(basename $f) |" >> /srv/e2e/r44/logs/iso-rpm-keyids.txt
  n=$((n+1))
done < /srv/e2e/r44/logs/iso-rpm-list.txt
echo "checked=$n failed=$bad"
echo "### packages per signing key"; awk '{print $4}' /srv/e2e/r44/logs/iso-rpm-keyids.txt | sort | uniq -c
sudo umount $M; rm -rf $DB
echo DONE
