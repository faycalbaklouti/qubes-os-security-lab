#!/bin/bash
set -u
exec 2>&1
W=$(mktemp -d /root/qi7-steps2.XXXXXX)
trap 'rm -rf "$W"' EXIT
cd "$W" || exit 1
echo "date: $(date -u +%FT%TZ) boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "KSM run: $(cat /sys/kernel/mm/ksm/run); MemTotal: $(grep MemTotal /proc/meminfo)"
grep -m1 'model name' /proc/cpuinfo
echo "--- timing, header with p=2^e"
for e in 4 5 6 7 8; do
python3 - $e <<'PY'
import hashlib, os, struct
h = b'scrypt\x00' + bytes([14]) + struct.pack('>II', 8, 1 << int(__import__("sys").argv[1])) + os.urandom(32)
h += hashlib.sha256(h).digest()[:16]
h += os.urandom(32)
open('backup-header.hmac', 'wb').write(h + os.urandom(207 - len(h)))
PY
  s=$(date +%s.%N)
  echo test | timeout 300 scrypt dec -f --passphrase dev:stdin-once backup-header.hmac /dev/null
  rc=$?
  t=$(date +%s.%N)
  echo "p=2^$e: rc=$rc after $(python3 -c "print('%.2f' % ($t - $s))") s"
done
echo "--- the same two commands with p=2^24"
python3 - <<'PY'
import hashlib, os, struct
h = b'scrypt\x00' + bytes([14]) + struct.pack('>II', 8, 1 << 24) + os.urandom(32)
h += hashlib.sha256(h).digest()[:16]
h += os.urandom(32)
open('backup-header.hmac', 'wb').write(h + os.urandom(207 - len(h)))
PY
echo test | timeout 60 scrypt dec -f --passphrase dev:stdin-once backup-header.hmac /dev/null; echo rc=$?
echo test | timeout 60 scrypt dec --passphrase dev:stdin-once backup-header.hmac /dev/null; echo rc=$?
echo "done: $(date -u +%FT%TZ)"
