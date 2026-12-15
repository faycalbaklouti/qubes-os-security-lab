#!/bin/bash
set -u
W=/root/e2e/qi7-11402
Q=e2e-qi7-bk
exec 9>/root/e2e/LOCK
flock -w 900 9 || { echo "lock timeout"; exit 1; }
rm -rf "$W"; mkdir -p "$W/bk" && cd "$W" || exit 1
cat > craft545.py
cleanup() {
  cd /root
  for v in $(qvm-ls --raw-list | grep -E "^$Q"); do qvm-remove -f "$v" >/dev/null 2>&1; done
  rm -rf "$W"
  echo "== cleanup: $(qvm-ls --raw-list | grep -c "^$Q") test qubes left; rpm -V: $(rpm -V python3-qubesadmin qubes-core-admin-client >/dev/null && echo clean || echo CHANGED)"
}
trap cleanup EXIT
runp() { echo "\$ $1"; bash -c "$1" 2>&1; echo "[exit $?]"; }
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
rpm -q python3-qubesadmin qubes-core-admin-client qubes-core-dom0 scrypt
rpm -V python3-qubesadmin qubes-core-admin-client && echo "rpm -V python3-qubesadmin qubes-core-admin-client: clean"
echo "== 1. a test qube with one firewall rule"
runp "qvm-create --class AppVM --label red --prop netvm= $Q"
runp "qvm-firewall $Q add drop"
runp "qvm-firewall $Q del --rule-no 0"
runp "qvm-firewall --raw $Q list"
printf 'qi7-test-passphrase' > pass
echo "== 2. back it up"
runp "qvm-backup --yes --passphrase-file pass $W/bk $Q"
B=$(ls $W/bk/qubes-* | head -1)
echo "backup file: $(basename $B) $(stat -c %s $B) bytes"
echo "== 3. make copies: one unchanged, one whose firewall.xml archive is not a tar file (encrypted with the same passphrase)"
runp "python3 craft545.py $B pass out"
echo "== 4. control: verify the unchanged copy"
runp "echo y | timeout 300 qvm-backup-restore --verify-only --passphrase-file pass out/repacked-honest.bk"
echo "== 5. verify the copy with the broken archive"
runp "echo y | timeout 300 qvm-backup-restore --verify-only --passphrase-file pass out/tar-error.bk"
echo "== 6. restore the copy with the broken archive"
runp "echo y | timeout 300 qvm-backup-restore --passphrase-file pass --rename-conflicting out/tar-error.bk"
for v in $(qvm-ls --raw-list | grep -E "^$Q" | grep -v -x "$Q"); do runp "qvm-firewall --raw $v list"; qvm-remove -f "$v" >/dev/null 2>&1; done
echo "== 7. control: restore the unchanged copy"
runp "echo y | timeout 300 qvm-backup-restore --passphrase-file pass --rename-conflicting out/repacked-honest.bk"
for v in $(qvm-ls --raw-list | grep -E "^$Q" | grep -v -x "$Q"); do runp "qvm-firewall --raw $v list"; done
echo "== done $(date -u +%FT%TZ)"
