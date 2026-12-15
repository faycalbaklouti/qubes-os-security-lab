#!/bin/bash
set -u
D=${WORKDIR:-/root/doc-check}/restore; B=$D/bk; rm -rf $B; mkdir -p $B/c $B/n $B/b
Q=${QUBE:-vault}
TEMPLATE=${TEMPLATE:-fedora-44-xfce}
hdr() { echo; echo "######## $*"; }
hdr "Environment"
echo "dom0, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-dom0 qubes-core-admin-client scrypt tar gzip bzip2; echo "enabled dom0 repositories: $(awk '/^\[/{s=$0} /^enabled *= *1/{printf "%s ", s}' /etc/yum.repos.d/qubes-dom0.repo 2>/dev/null)"; xl info | grep -E "xen_version" | tr '\n' ' '; echo; echo "KSM run flag: $(cat /sys/kernel/mm/ksm/run)"
qvm-check -q $Q 2>/dev/null && { echo "unexpected: a qube named $Q exists"; exit 4; }
qvm-create --class AppVM --template $TEMPLATE --label black --prop netvm= --prop memory=800 --prop maxmem=0 $Q; echo "create $Q rc=$?"
qvm-start $Q; echo "start $Q rc=$?"
hdr "Test data in the qube's private volume: a text file, 24 MB of compressible text, 110 MiB of random data"
timeout 300 qvm-run -p --no-gui $Q 'cd /home/user && printf "account 12345678 balance 100.00\n" > notes.txt && head -c 18000000 /dev/urandom | base64 > text.b64 && head -c 115343360 /dev/urandom > random.bin && sync && ls -la notes.txt text.b64 random.bin && sha256sum notes.txt text.b64 random.bin' </dev/null 2>&1 | tee $B/orig-sha.txt
qvm-shutdown --wait --timeout 120 $Q; echo "shutdown rc=$?"
printf '%s\n' 'correct horse battery staple' > $B/pass
hdr "qvm-backup (defaults: encrypted, compressed)"
timeout 900 qvm-backup --yes --passphrase-file $B/pass $B/c/ $Q > $B/c.out 2>&1 </dev/null; rc=$?; echo "[qvm-backup rc=$rc]"; [ $rc -ne 0 ] && tail -5 $B/c.out
hdr "qvm-backup --no-compress"
timeout 900 qvm-backup --yes --no-compress --passphrase-file $B/pass $B/n/ $Q > $B/n.out 2>&1 </dev/null; rc=$?; echo "[qvm-backup rc=$rc]"; [ $rc -ne 0 ] && tail -5 $B/n.out
hdr "qvm-backup --compress-filter bzip2"
timeout 900 qvm-backup --yes --compress-filter bzip2 --passphrase-file $B/pass $B/b/ $Q > $B/b.out 2>&1 </dev/null; rc=$?; echo "[qvm-backup rc=$rc]"; [ $rc -ne 0 ] && tail -5 $B/b.out
for f in $B/c/qubes-* $B/n/qubes-* $B/b/qubes-*; do
  echo "--- $(basename $(dirname $f))/$(basename $f) ($(stat -c %s $f) bytes), members:"
  tar -i -tvf $f | awk '{print "    " $3, $6}'
  sha256sum $f | sed -e "s|$B/||"
done
qvm-remove -f $Q; echo "removed $Q rc=$?"
echo "[[BACKUPS-END $(date -u +%FT%TZ)]]"
