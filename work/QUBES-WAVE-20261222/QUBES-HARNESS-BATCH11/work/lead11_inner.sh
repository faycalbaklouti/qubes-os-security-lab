#!/bin/bash
set -u
unset TMPDIR
mount -t tmpfs tmpfs /tmp
mkdir -p /tmp/qubesbin /tmp/rt/qubes-backup-location /tmp/private
export XDG_RUNTIME_DIR=/tmp/rt
echo "FAKE_BACKUP_PAYLOAD" > /tmp/private/secret-vault-2026.backup
cat > /tmp/qubesbin/tar2qfile <<'EOF'
#!/bin/bash
echo "TAR2QFILE_CALLED argv1=$1 nargs=$#"
if [ "${TAR2QFILE_EARLY_EXIT:-0}" = "1" ]; then
  head -c 16 "$1" >/dev/null
  exit 0
fi
if [ "${TAR2QFILE_FAIL:-0}" = "1" ]; then
  exit 2
fi
cat "$1" >/dev/null
EOF
chmod +x /tmp/qubesbin/tar2qfile
mkdir -p /usr/lib/qubes 2>/dev/null || true
mount --bind /tmp/qubesbin /usr/lib/qubes 2>/dev/null || {
  mount -t tmpfs tmpfs /usr/lib/qubes
  cp /tmp/qubesbin/tar2qfile /usr/lib/qubes/tar2qfile
}
MYPID=$$
MYSTART=$(cut -f 22 -d " " "/proc/$MYPID/stat")
SVC="<lanes>/qubeswave/trees/r44/qubes-core-agent-linux/qubes-rpc/qubes.RestoreById"

echo "=== [11A] File-mode RestoreById: stderr leaks registered backup path ==="
printf "%s %s\n%s\n" "$MYPID" "$MYSTART" "/tmp/private/secret-vault-2026.backup" > "$XDG_RUNTIME_DIR/qubes-backup-location/idfile01"
printf "qubes.xml\n" | timeout 3 bash "$SVC" idfile01 2>&1
echo "rc=$?"

echo "=== [11B] Command-mode RestoreById: stderr leaks cmd + early SIGPIPE abort leaks FIFO dir ==="
printf "%s %s\n%s\n" "$MYPID" "$MYSTART" "dd if=/dev/zero bs=65536 count=200 status=none" > "$XDG_RUNTIME_DIR/qubes-backup-location/idcmd01"
BEFORE_DIRS=$(find /tmp -maxdepth 1 -name "tmp.*" | wc -l)
printf "qubes.xml\n" | TAR2QFILE_EARLY_EXIT=1 timeout 3 bash "$SVC" idcmd01 > /tmp/11b.out 2>&1
RC11B=$?
cat /tmp/11b.out
echo "rc=$RC11B"
AFTER_DIRS=$(find /tmp -maxdepth 1 -name "tmp.*" | wc -l)
echo "Leaked /tmp/tmp.* dirs after SIGPIPE early exit: before=$BEFORE_DIRS after=$AFTER_DIRS"
ls -la /tmp/tmp.* 2>/dev/null || true

echo "=== [11C] Command-mode RestoreById: tar2qfile exits non-zero (without opening FIFO) under set -e leaks FIFO + wedged bg process ==="
printf "%s %s\n%s\n" "$MYPID" "$MYSTART" "echo SECRET_TOKEN_XYZ_CMD_LEAK" > "$XDG_RUNTIME_DIR/qubes-backup-location/idcmd02"
BEFORE_DIRS2=$(find /tmp -maxdepth 1 -name "tmp.*" | wc -l)
printf "qubes.xml\n" | TAR2QFILE_FAIL=1 timeout 3 bash "$SVC" idcmd02 > /tmp/11c.out 2>&1
RC11C=$?
cat /tmp/11c.out
echo "rc=$RC11C"
AFTER_DIRS2=$(find /tmp -maxdepth 1 -name "tmp.*" | wc -l)
echo "Leaked /tmp/tmp.* dirs after early failure: before=$BEFORE_DIRS2 after=$AFTER_DIRS2"
ls -la /tmp/tmp.* 2>/dev/null || true
echo "Wedged background process still blocked on FIFO open(O_WRONLY):"
ps -eo pid,ppid,stat,wchan:20,args | grep -E "qubes\.RestoreById" | grep -v grep || true
for fifo in /tmp/tmp.*/backup-data; do [ -p "$fifo" ] && timeout 1 cat "$fifo" >/dev/null 2>&1 || true; done
