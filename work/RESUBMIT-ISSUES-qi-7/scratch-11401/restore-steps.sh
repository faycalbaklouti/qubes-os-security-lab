#!/bin/bash
# qubes-issues#11401: the steps of the issue, run as written in dom0. No qube is needed.
# Usage: restore-steps.sh <log2 of p for the steps> [more values of log2(p) to time with the same steps]
# LOCK=0 skips /root/e2e/LOCK (for a short functional check on a lab that measures nothing).
set -u
MAIN="${1:-14}"
shift
[ "${LOCK:-1}" = 1 ] && { exec 9>/root/e2e/LOCK; flock -w 3300 9 || { echo "lock timeout"; exit 1; }; }
W=$(mktemp -d /root/qi7-11401.XXXXXX)
ls -d /var/tmp/restore* 2>/dev/null | sort > "$W.tmp-before"
cleanup() {
  cd /
  for d in $(ls -d /var/tmp/restore* 2>/dev/null | sort | comm -13 "$W.tmp-before" -); do rm -rf "$d"; done
  rm -rf "$W" "$W.tmp-before"
  echo "== cleanup: scratch directory removed; rpm -V python3-qubesadmin: $(rpm -V python3-qubesadmin >/dev/null && echo clean || echo CHANGED)"
}
trap cleanup EXIT
cd "$W" || exit 1
step() {
  local s rc
  s=$(cat)
  printf '%s\n' "$s" | sed '1s/^/$ /'
  bash -c "$s" 2>&1
  rc=$?
  [ "$rc" = 0 ] || echo "[exit $rc]"
}
steps() {
  step <<'EOF'
echo version=4 > backup-header
EOF
  step <<EOF
python3 - <<'PY'
import hashlib, os, struct
h = b'scrypt\x00' + bytes([14]) + struct.pack('>II', 8, 1 << $1) + os.urandom(32)
h += hashlib.sha256(h).digest()[:16]
open('backup-header.hmac', 'wb').write(h + os.urandom(207 - len(h)))
PY
EOF
  step <<'EOF'
tar -cf backup.tar backup-header backup-header.hmac
EOF
  step <<'EOF'
echo test > passphrase
EOF
  step <<'EOF'
time qvm-backup-restore --verify-only --passphrase-file passphrase backup.tar
EOF
}
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
rpm -q qubes-core-admin-client python3-qubesadmin scrypt
rpm -V python3-qubesadmin && echo "rpm -V python3-qubesadmin: clean"
grep -m1 'model name' /proc/cpuinfo
echo "KSM run: $(cat /sys/kernel/mm/ksm/run); memory in MiB: $(free -m | awk 'NR==2{print $2}') RAM, $(free -m | awk 'NR==3{print $2}') swap"
echo "== the steps of the issue, with p = 2^$MAIN"
steps "$MAIN"
echo "== without -f, scrypt itself on the same file"
step <<'EOF'
scrypt dec --passphrase file:passphrase backup-header.hmac /dev/null; echo rc=$?
EOF
for p in "$@"; do
  echo "== the same steps with p = 2^$p"
  steps "$p"
done
echo "== done $(date -u +%FT%TZ)"
