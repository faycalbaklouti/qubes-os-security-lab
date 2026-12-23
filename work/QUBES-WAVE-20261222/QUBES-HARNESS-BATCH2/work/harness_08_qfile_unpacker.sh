#!/bin/sh
set -u

SRC="<lanes>/qubeswave/trees/r44/qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c"
WORK="<lanes>/QUBES-HARNESS-BATCH2/work"
TMPDIR="$WORK/tmp_08"
rm -rf "$TMPDIR"
mkdir -p "$TMPDIR"

echo "=== Q44-G-0150-02: SUID-root qfile-unpacker arbitrary unmount, QREXEC_REMOTE_DOMAIN traversal, and mount(abs,abs) TOCTOU ==="

gcc -Wall -Wextra -g -fsanitize=address,undefined \
    -I<lanes>/qubeswave/trees/r44/qubes-core-agent-linux/qubes-rpc \
    -I<lanes>/qubeswave/trees/r44/qubes-linux-utils/qrexec-lib \
    "$SRC" "$WORK/harness_08_stubs.c" -o "$TMPDIR/qfile_unpacker_asan" 2>&1
BUILD_RC=$?
echo "[BUILD ASAN/UBSAN] rc=$BUILD_RC"
if [ "$BUILD_RC" -ne 0 ]; then
    exit 1
fi

gcc -Wall -Wextra -g \
    -I<lanes>/qubeswave/trees/r44/qubes-core-agent-linux/qubes-rpc \
    -I<lanes>/qubeswave/trees/r44/qubes-linux-utils/qrexec-lib \
    "$SRC" "$WORK/harness_08_stubs.c" -o "$TMPDIR/qfile_unpacker_plain" 2>&1

unshare -m sh -s "$TMPDIR" <<'INNER'
set -u
T="$1"
chmod 755 "$T"
mkdir -p "$T/root_mnt" "$T/root_mnt2" "$T/user_dir/sub"
chown 1000:1000 "$T/user_dir" "$T/user_dir/sub"
chmod 755 "$T/root_mnt" "$T/root_mnt2" "$T/user_dir" "$T/user_dir/sub"

mount -t tmpfs -o mode=755,uid=1000,gid=1000 tmpfs /home/ubuntu

mount -t tmpfs -o mode=755 tmpfs "$T/root_mnt"
BEFORE_M1=$(grep -c " $T/root_mnt " /proc/self/mountinfo || true)
ASAN_OPTIONS=detect_leaks=0 "$T/qfile_unpacker_asan" 1000 "$T/root_mnt" < /dev/null
RC1=$?
AFTER_M1=$(grep -c " $T/root_mnt " /proc/self/mountinfo || true)
echo "[TEST 1: zero-race arbitrary mountpoint unmount] rc=$RC1 mounted_before=$BEFORE_M1 mounted_after=$AFTER_M1"

mount -t tmpfs -o mode=755 tmpfs "$T/root_mnt2"
BEFORE_M2=$(grep -c " $T/root_mnt2 " /proc/self/mountinfo || true)
TRAVERSAL="../../../../../../..$T/root_mnt2"
ASAN_OPTIONS=detect_leaks=0 QREXEC_REMOTE_DOMAIN="$TRAVERSAL" "$T/qfile_unpacker_asan" 1000 < /dev/null
RC2=$?
AFTER_M2=$(grep -c " $T/root_mnt2 " /proc/self/mountinfo || true)
echo "[TEST 2: QREXEC_REMOTE_DOMAIN path traversal unmount] remote_domain=$TRAVERSAL rc=$RC2 mounted_before=$BEFORE_M2 mounted_after=$AFTER_M2"

if command -v strace >/dev/null 2>&1; then
    strace -e trace=mount,umount2 -o "$T/mount.strace" "$T/qfile_unpacker_plain" 1000 "$T/user_dir/sub" < /dev/null
    RC3=$?
    echo "[TEST 3: mount(abs_path, abs_path) two-lookup trace] rc=$RC3"
    cat "$T/mount.strace"
else
    ASAN_OPTIONS=detect_leaks=0 "$T/qfile_unpacker_asan" 1000 "$T/user_dir/sub" < /dev/null
    RC3=$?
    echo "[TEST 3: non-mounted dir bind-mount+unmount (strace absent)] rc=$RC3"
fi

if [ "$BEFORE_M1" -ge 1 ] && [ "$AFTER_M1" -eq 0 ] && [ "$BEFORE_M2" -ge 1 ] && [ "$AFTER_M2" -eq 0 ]; then
    echo "RESULT: REPRODUCED"
    exit 0
else
    echo "RESULT: FAILED"
    exit 1
fi
INNER
FINAL_RC=$?
rm -rf "$TMPDIR"
exit "$FINAL_RC"
