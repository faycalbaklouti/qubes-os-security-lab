#!/bin/bash
# EXP-U28-ver finding 02, part 1: real Qubes OS 4.3.2 backups of a test qube (compressed default, and uncompressed)
set -u
. /root/u28v/lib.sh
Q=e2e-u28v-bk
B=/root/u28v/bk; mkdir -p $B/c $B/n
echo "== F02a dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-dom0 qubes-core-admin-client scrypt tar gzip
qvm-check -q $Q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label gray --prop netvm= --prop memory=1000 --prop maxmem=0 --prop qrexec_timeout=420 $Q
ready $Q || { echo "ABORT: $Q not ready"; exit 3; }
hdr "test data in the qube's private volume: a text file, 24 MiB of compressible text, 110 MiB of random data"
timeout 600 qvm-run -p --no-gui $Q 'cd /home/user && printf "account 12345678 balance 100.00\n" > notes.txt && head -c 18000000 /dev/urandom | base64 > text.b64 && head -c 115343360 /dev/urandom > random.bin && sync && ls -la notes.txt text.b64 random.bin && sha256sum notes.txt text.b64 random.bin' </dev/null 2>&1 | tee /root/u28v/out/f02-orig-sha.txt
qvm-shutdown --wait --timeout 180 $Q; echo "shutdown rc=$?"
printf '%s\n' 'correct horse battery staple u28v' > $B/pass
hdr "qvm-backup (defaults: encrypted, compressed)"
rm -f $B/c/qubes-backup-*
timeout 1500 qvm-backup --yes --passphrase-file $B/pass $B/c/ $Q </dev/null 2>&1 | tail -4; echo "[qvm-backup rc=$?]"
ls -la $B/c/
hdr "qvm-backup --no-compress"
rm -f $B/n/qubes-backup-*
timeout 1500 qvm-backup --yes --no-compress --passphrase-file $B/pass $B/n/ $Q </dev/null 2>&1 | tail -4; echo "[qvm-backup rc=$?]"
ls -la $B/n/
for f in $B/c/qubes-backup-* $B/n/qubes-backup-*; do echo "--- members of $f:"; tar -i -tvf $f | cut -c1-120; sha256sum $f; done
echo "[[F02a-END $(date -u +%FT%TZ)]]"
