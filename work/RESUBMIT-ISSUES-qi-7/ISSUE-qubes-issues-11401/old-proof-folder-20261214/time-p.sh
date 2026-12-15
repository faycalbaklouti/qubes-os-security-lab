#!/bin/bash
set -u
cd "$(dirname "$0")" || exit 1
echo "host: $(hostname) date: $(date -u +%FT%TZ)"
scrypt --version
grep -m1 'model name' /proc/cpuinfo
for e in 4 5 6 7 8; do
  python3 - "$e" <<'PY'
import hashlib, os, struct, sys
e = int(sys.argv[1])
h = b'scrypt\x00' + bytes([14]) + struct.pack('>II', 8, 1 << e) + os.urandom(32)
h += hashlib.sha256(h).digest()[:16]
h += os.urandom(32)
open('h-p%d.hmac' % e, 'wb').write(h + os.urandom(207 - len(h)))
PY
  s=$(date +%s.%N)
  echo test | timeout 300 scrypt dec -f --passphrase dev:stdin-once "h-p$e.hmac" /dev/null
  rc=$?
  t=$(date +%s.%N)
  echo "logN=14 r=8 p=2^$e: rc=$rc after $(echo "$t - $s" | bc -l | cut -c1-6) s"
  rm -f "h-p$e.hmac"
done
