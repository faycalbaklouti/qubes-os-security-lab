#!/bin/bash
set -u
exec 2>&1
W=$(mktemp -d /root/qi7-steps.XXXXXX)
trap 'rm -rf "$W"' EXIT
cd "$W" || exit 1
echo "date: $(date -u +%FT%TZ) boot_id: $(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
rpm -q scrypt python3-qubesadmin
echo "KSM run: $(cat /sys/kernel/mm/ksm/run)"
echo "--- step 1"
python3 - <<'PY'
import hashlib, os, struct
h = b'scrypt\x00' + bytes([14]) + struct.pack('>II', 8, 1 << 16) + os.urandom(32)
h += hashlib.sha256(h).digest()[:16]
h += os.urandom(32)
open('backup-header.hmac', 'wb').write(h + os.urandom(207 - len(h)))
PY
ls -l backup-header.hmac
echo "--- step 2"
echo test | timeout 60 scrypt dec -f --passphrase dev:stdin-once backup-header.hmac /dev/null; echo rc=$?
echo test | timeout 60 scrypt dec --passphrase dev:stdin-once backup-header.hmac /dev/null; echo rc=$?
echo "done: $(date -u +%FT%TZ)"
