#!/bin/bash
# qubes-doc user/how-to-guides/backup-emergency-restore-v4.rst, part 1: two real backups of a test qube made with qvm-backup
# on bare-metal Qubes OS 4.3.2 (defaults: encrypted and compressed; and --no-compress).
# The restore steps run elsewhere, on a GNU/Linux system without Qubes tools.
set -u
D=/root/e2e/doc-run/restore; B=$D/bk; rm -rf $B; mkdir -p $B/c $B/n
Q=vault
hdr() { echo; echo "######## $*"; }
hdr "Environment"
echo "bare-metal dom0, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-dom0 qubes-core-admin-client scrypt tar gzip; echo "KSM run flag: $(cat /sys/kernel/mm/ksm/run)"
qvm-check -q $Q 2>/dev/null && { echo "unexpected: a qube named $Q exists"; exit 4; }
qvm-create --class AppVM --template fedora-44-xfce --label black --prop netvm= --prop memory=800 --prop maxmem=0 $Q; echo "create $Q rc=$?"
qvm-start $Q; echo "start $Q rc=$?"
hdr "Test data in the qube's private volume: a text file, 24 MB of compressible text, 110 MiB of random data"
timeout 300 qvm-run -p --no-gui $Q 'cd /home/user && printf "account 12345678 balance 100.00\n" > notes.txt && head -c 18000000 /dev/urandom | base64 > text.b64 && head -c 115343360 /dev/urandom > random.bin && sync && ls -la notes.txt text.b64 random.bin && sha256sum notes.txt text.b64 random.bin' </dev/null 2>&1 | tee $B/orig-sha.txt
qvm-shutdown --wait --timeout 120 $Q; echo "shutdown rc=$?"
printf '%s\n' 'correct horse battery staple' > $B/pass
hdr "qvm-backup (defaults: encrypted, compressed)"
timeout 900 qvm-backup --yes --passphrase-file $B/pass $B/c/ $Q > $B/c.out 2>&1 </dev/null; rc=$?; echo "[qvm-backup rc=$rc]"; [ $rc -ne 0 ] && tail -5 $B/c.out
hdr "qvm-backup --no-compress"
timeout 900 qvm-backup --yes --no-compress --passphrase-file $B/pass $B/n/ $Q > $B/n.out 2>&1 </dev/null; rc=$?; echo "[qvm-backup rc=$rc]"; [ $rc -ne 0 ] && tail -5 $B/n.out
for f in $B/c/qubes-* $B/n/qubes-*; do
  echo "--- $(basename $(dirname $f))/$(basename $f) ($(stat -c %s $f) bytes), members:"
  tar -i -tvf $f | awk '{print "    " $3, $6}'
  sha256sum $f | sed -e "s|$B/||"
done
qvm-remove -f $Q; echo "removed $Q rc=$?"
echo "[[BACKUPS-END $(date -u +%FT%TZ)]]"
