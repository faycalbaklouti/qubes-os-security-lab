#!/bin/bash
# backup-emergency-restore-v4.rst, part 1: real backups of a test qube made with qvm-backup on bare-metal Qubes OS 4.3.2
# (default: encrypted and compressed; and one with --no-compress). The restore steps run elsewhere, on a system without Qubes tools.
set -u
D=/root/e2e/u28v; B=$D/bk; mkdir -p $B/c $B/n
Q=e2e-u28v-bk
hdr() { echo; echo "######## $*"; }
echo "== bare-metal dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-dom0 qubes-core-admin-client scrypt tar gzip; df -h $D | tail -1
qvm-check -q $Q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label gray --prop netvm= --prop memory=800 --prop maxmem=0 $Q
qvm-start --skip-if-running $Q; echo "start $Q rc=$?"
hdr "test data in the qube's private volume: a text file, 24 MB of compressible text, 110 MiB of random data"
timeout 300 qvm-run -p --no-gui $Q 'cd /home/user && printf "account 12345678 balance 100.00\n" > notes.txt && head -c 18000000 /dev/urandom | base64 > text.b64 && head -c 115343360 /dev/urandom > random.bin && sync && ls -la notes.txt text.b64 random.bin && sha256sum notes.txt text.b64 random.bin' </dev/null 2>&1 | tee $B/f02-orig-sha.txt
qvm-shutdown --wait --timeout 120 $Q; echo "shutdown rc=$?"
printf '%s\n' 'correct horse battery staple' > $B/pass
hdr "qvm-backup (defaults: encrypted, compressed)"
rm -f $B/c/qubes-backup-*
timeout 900 qvm-backup --yes --passphrase-file $B/pass $B/c/ $Q </dev/null 2>&1 | tail -4; echo "[qvm-backup rc=${PIPESTATUS[0]}]"
hdr "qvm-backup --no-compress"
rm -f $B/n/qubes-backup-*
timeout 900 qvm-backup --yes --no-compress --passphrase-file $B/pass $B/n/ $Q </dev/null 2>&1 | tail -4; echo "[qvm-backup rc=${PIPESTATUS[0]}]"
for f in $B/c/qubes-backup-* $B/n/qubes-backup-*; do echo "--- $f ($(stat -c %s $f) bytes), members:"; tar -i -tvf $f | awk '{print "    " $3, $6}'; sha256sum $f; done
qvm-remove -f $Q; echo "removed $Q rc=$?"
echo "[[F02a-END $(date -u +%FT%TZ)]]"
