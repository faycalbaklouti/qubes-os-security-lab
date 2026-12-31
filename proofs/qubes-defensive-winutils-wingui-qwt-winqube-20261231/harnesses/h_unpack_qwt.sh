#!/bin/sh
# Source-bound test for tools/unpack-qwt-installer.sh of qvm-create-windows-qube. The script runs as it is at the
# base commit and at the patched commit, in a sandbox where udisksctl is a stub. loop-setup fails when LOOP_FAIL=1,
# and mount fails when it is given an empty device name. The stub of sleep returns at once and stops the script
# after 5 calls, which stands for the loop that waits for ever.
#
# Usage: h_unpack_qwt.sh SCRIPT CASE      (VARIANT names the build in the output)
# The stubs are written as single quoted text on purpose, and the checks are strings for eval, which reads rc.
# shellcheck disable=SC2016,SC2034,SC2012
set -u
SCRIPT=${1:?script}
CASE=${2:?case}
WORK=$(mktemp -d "${TMPDIR:-/tmp}/unpack-test.XXXXXX") || exit 2
trap 'rm -rf "$WORK"' EXIT INT TERM
mkdir -p "$WORK/bin" "$WORK/tools/auto-qwt" "$WORK/mnt"
: > "$WORK/tools/qwt-installer.iso"
echo installer > "$WORK/mnt/setup.exe"
: > "$WORK/calls"
: > "$WORK/sleeps"

stub() {
    printf '#!/bin/sh\n%s\n' "$2" > "$WORK/bin/$1"
    chmod +x "$WORK/bin/$1"
}
stub udisksctl 'echo "$*" >> "$CALLS"
case "$1" in
loop-setup)
    [ "${LOOP_FAIL:-0}" = 1 ] && { echo "Error setting up loop device" >&2; exit 1; }
    echo "Mapped file qwt-installer.iso as /dev/loop99." ;;
mount)
    [ -n "$3" ] || { echo "Error mounting" >&2; exit 1; }
    echo "Mounted /dev/loop99 at $MNT." ;;
esac
exit 0'
stub sleep 'echo x >> "$SLEEPS"
[ "$(wc -l < "$SLEEPS")" -gt 5 ] && kill -KILL "$PPID"
exit 0'

export CALLS="$WORK/calls" SLEEPS="$WORK/sleeps" MNT="$WORK/mnt"
PATH="$WORK/bin:$PATH"
export PATH

failures=0
check() {
    if eval "$2"; then
        printf '  %-66s %s\n' "$1" ok
    else
        printf '  %-66s %s\n' "$1" FAILED
        failures=$((failures + 1))
    fi
}
run() {
    (cd "$WORK/tools" && bash "$SCRIPT" > "$WORK/stdout" 2> "$WORK/stderr")
    rc=$?
}

echo "[${VARIANT:-fix}] case $CASE"
case "$CASE" in
loop_setup_fails)
    LOOP_FAIL=1 run
    check "the script exits with 1 instead of waiting" '[ "$rc" -eq 1 ]'
    check "it does not retry the mount of an empty device" '[ ! -s "$SLEEPS" ]'
    ;;
unpacks_the_installer)
    run
    check "the script succeeds" '[ "$rc" -eq 0 ]'
    check "the installer is copied into auto-qwt" '[ -f "$WORK/tools/auto-qwt/installer/setup.exe" ]'
    check "the loop device is unmounted and deleted" 'grep -q "^unmount" "$CALLS" && grep -q "^loop-delete" "$CALLS"'
    ;;
*)
    echo "unknown case: $CASE" >&2
    exit 2
    ;;
esac

if [ "$failures" -eq 0 ]; then echo "  => PASS"; else echo "  => FAIL"; fi
[ "$failures" -eq 0 ]
