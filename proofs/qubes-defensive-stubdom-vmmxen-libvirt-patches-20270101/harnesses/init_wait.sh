#!/bin/bash
# Runs the part of the stubdomain init script that waits for the QEMU QMP
# socket, in a shell of the given kind, with a QEMU stand-in that either
# exits at once or creates the socket after a moment.
#
# usage: init_wait.sh INIT_SCRIPT {dead_qemu|live_qemu}_{dash|bash|busybox}
#
# The stubdomain runs BusyBox sh; the host busybox stands in for it. A
# wait that never ends is cut off by timeout, which is the only use of
# time in this check.
set -u
init="$1"
scenario="$2"
kind="${scenario%%_qemu_*}"
shell="${scenario##*_}"

case "$shell" in
    dash) sh_cmd=(dash) ;;
    bash) sh_cmd=(bash) ;;
    busybox) sh_cmd=(busybox sh) ;;
    *) echo "unknown shell '$shell'" >&2; exit 2 ;;
esac

run_dir="$(mktemp -d /tmp/init-wait.XXXXXX)"
trap 'rm -rf "$run_dir"' EXIT

# From the line that records the QEMU pid to the end of the wait loop.
sed -n '/^qemu_pid=\$!/,/done$/p' "$init" |
    sed "s#/tmp/qemu.qmp#$run_dir/qemu.qmp#g" >"$run_dir/wait.inc"
if ! grep -q 'qemu.qmp' "$run_dir/wait.inc"; then
    echo "wait loop not found in $init" >&2
    exit 2
fi

{
    echo 'set -e'
    case "$kind" in
        dead) echo "sh -c 'exit 3' &" ;;
        live) echo "(sleep 0.3; : >'$run_dir/qemu.qmp'; sleep 2) &" ;;
    esac
    cat "$run_dir/wait.inc"
    echo 'echo REACHED_SOCKET'
} >"$run_dir/script.sh"

out="$(timeout 5 "${sh_cmd[@]}" "$run_dir/script.sh" 2>&1)"
rc=$?

case "$kind" in
    dead)
        if [ "$rc" -ne 0 ] && [ "$rc" -ne 124 ] && [[ "$out" != *REACHED_SOCKET* ]]; then
            echo "PASS $scenario (init ended with status $rc)"
            exit 0
        fi
        echo "FAIL $scenario (status $rc, 124 means the wait never ended)"
        exit 1
        ;;
    live)
        if [ "$rc" -eq 0 ] && [[ "$out" == *REACHED_SOCKET* ]]; then
            echo "PASS $scenario"
            exit 0
        fi
        echo "FAIL $scenario (status $rc)"
        exit 1
        ;;
esac
