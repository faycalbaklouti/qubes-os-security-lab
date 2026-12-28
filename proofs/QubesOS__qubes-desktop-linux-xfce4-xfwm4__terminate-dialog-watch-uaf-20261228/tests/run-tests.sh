#!/bin/bash
# Run the scenarios of xfwm4_dialog_test against one xfwm4 binary. Each scenario
# gets its own X server, session bus and xfwm4.
#
# Usage: run-tests.sh <label> <xfwm4 binary> <expect> <output dir> [scenario...]
#   expect clean   every scenario passes, xfwm4 exits 0, no sanitizer report and no
#                  GLib critical in its log
#   expect uaf     destroy and unmap must end in the AddressSanitizer
#                  heap-use-after-free, first reported in terminateCloseDialog or
#                  terminateProcessIO; the other scenarios must be clean
#   expect report  print the result of every scenario and never fail
#
# With STRACE=1 xfwm4 runs under strace and <output dir>/<label>-<scenario>-strace-summary.txt
# lists its kill() calls and its close() calls that fail.
set -u

LABEL="$1"
XFWM4="$2"
EXPECT="$3"
OUT="$4"
shift 4
SCENARIOS="${*:-destroy unmap dialog-actions responsive churn}"
TEST_BIN="${TEST_BIN:-/work/tests/xfwm4_dialog_test}"
SANITIZER_ENV="ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=print_stacktrace=1"
SCRATCH="$(mktemp -d /tmp/run-tests.XXXXXX)"

stop_all() {
    local p comm

    for p in /proc/[0-9]*; do
        comm="$(cat "$p/comm" 2>/dev/null)"
        case "$comm" in
            Xvfb|xfwm4|xfconfd|dbus-daemon|helper-dialog)
                kill -KILL "${p#/proc/}" 2>/dev/null
                ;;
        esac
    done
    wait 2>/dev/null
}

start_session() {
    local prefix="$1" xfifo="$SCRATCH/xfd" dfifo="$SCRATCH/dbus"

    rm -f "$xfifo" "$dfifo"
    mkfifo "$xfifo" "$dfifo"
    Xvfb -displayfd 3 -screen 0 1280x800x24 -nolisten tcp 3>"$xfifo" > "$prefix-xvfb.log" 2>&1 &
    read -r XDISPLAY < "$xfifo"
    export DISPLAY=":$XDISPLAY"
    dbus-daemon --session --nofork --print-address=3 3>"$dfifo" > "$prefix-dbus.log" 2>&1 &
    read -r DBUS_SESSION_BUS_ADDRESS < "$dfifo"
    export DBUS_SESSION_BUS_ADDRESS
}

start_strace() {
    local prefix="$1" pid="$2" fifo="$SCRATCH/strace-err"

    rm -f "$fifo"
    mkfifo "$fifo"
    strace -f -p "$pid" -e trace=kill,close -o "$prefix-strace.log" 2> "$fifo" &
    strace_pid=$!
    exec 5< "$fifo"
    read -r -u 5 _
}

stop_strace() {
    local prefix="$1" pid="$2"

    wait "$strace_pid" 2>/dev/null
    exec 5<&-
    {
        echo "kill and failing close calls made by xfwm4 (pid $pid), in order:"
        grep -E "^(\[pid +)?${pid}\]? +(kill\(|close\(.*EBADF)" "$prefix-strace.log"
    } > "$prefix-strace-summary.txt"
}

sanitizer_reports() {
    grep -c -E 'ERROR: (Address|Leak)Sanitizer|runtime error:|SUMMARY: (Address|Undefined)Sanitizer' "$1"
}

glib_criticals() {
    grep -c -E '\-CRITICAL' "$1"
}

mkdir -p "$OUT"
{
    echo "label=$LABEL expect=$EXPECT"
    echo "xfwm4: $XFWM4"
    sha256sum "$XFWM4" /usr/lib64/xfce4/xfwm4/helper-dialog
} > "$OUT/$LABEL-binaries.txt"

trap 'stop_all; rm -rf "$SCRATCH"' EXIT
status=0
printf '%-16s %-16s %-8s %-8s %-8s %-6s %s\n' arm scenario test xfwm4 sanitizer glib verdict
for s in $SCENARIOS; do
    prefix="$OUT/$LABEL-$s"
    stop_all
    start_session "$prefix"
    env $SANITIZER_ENV "$XFWM4" > "$prefix-xfwm4.log" 2>&1 &
    wm=$!
    if [ -n "${STRACE:-}" ]; then
        start_strace "$prefix" "$wm"
    fi
    XFWM4_PID=$wm timeout 180 env $SANITIZER_ENV "$TEST_BIN" "$s" > "$prefix-test.log" 2>&1
    test_rc=$?
    kill -TERM "$wm" 2>/dev/null
    wait "$wm" 2>/dev/null
    wm_rc=$?
    if [ -n "${STRACE:-}" ]; then
        stop_strace "$prefix" "$wm"
    fi
    san=$(sanitizer_reports "$prefix-xfwm4.log")
    crit=$(glib_criticals "$prefix-xfwm4.log")
    uaf=0
    if grep -q 'ERROR: AddressSanitizer: heap-use-after-free' "$prefix-xfwm4.log" &&
       grep -q -E '#0 .* in terminate(CloseDialog|ProcessIO) ' "$prefix-xfwm4.log"; then
        uaf=1
    fi

    case "$EXPECT:$s" in
        report:*)
            if [ "$test_rc" -eq 0 ] && [ "$wm_rc" -eq 0 ] && [ "$san" -eq 0 ] && [ "$crit" -eq 0 ]; then
                verdict="clean"
            else
                verdict="not clean"
            fi
            ;;
        uaf:destroy|uaf:unmap)
            if [ "$uaf" = 1 ] && [ "$test_rc" -ne 0 ] && [ "$wm_rc" -ne 0 ]; then
                verdict="UAF reproduced (expected)"
            else
                verdict="UNEXPECTED: no use-after-free"
                status=1
            fi
            ;;
        *)
            if [ "$test_rc" -eq 0 ] && [ "$wm_rc" -eq 0 ] && [ "$san" -eq 0 ] && [ "$crit" -eq 0 ]; then
                verdict="clean (expected)"
            else
                verdict="UNEXPECTED: not clean"
                status=1
            fi
            ;;
    esac
    printf '%-16s %-16s %-8s %-8s %-8s %-6s %s\n' "$LABEL" "$s" "$test_rc" "$wm_rc" "$san" "$crit" "$verdict"
done
exit "$status"
