#!/bin/sh
# Lane SPLIT2: check the reproducer for the scrypt split-out of qubes-issues#11383
set -u
cd "$(dirname "$0")"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
scrypt --version 2>&1 | head -1
python3 - <<'PY'
import hashlib, os, struct
h = b'scrypt\x00' + bytes([14]) + struct.pack('>II', 8, 1 << 24) + os.urandom(32)
h += hashlib.sha256(h).digest()[:16]
h += os.urandom(32)
open('backup-header.hmac', 'wb').write(h + os.urandom(207 - len(h)))
PY
ls -l backup-header.hmac
echo "--- with -f (as qvm-backup-restore runs it)"
start=$(date +%s.%N)
echo test | timeout 30 scrypt dec -f --passphrase dev:stdin-once backup-header.hmac /dev/null; rc=$?
echo "rc=$rc elapsed=$(echo "$(date +%s.%N) - $start" | bc)"
echo "--- without -f"
echo test | timeout 30 scrypt dec --passphrase dev:stdin-once backup-header.hmac /dev/null; echo "rc=$?"
