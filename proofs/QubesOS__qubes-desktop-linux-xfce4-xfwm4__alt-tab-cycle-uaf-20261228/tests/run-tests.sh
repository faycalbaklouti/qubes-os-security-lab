#!/bin/bash
# Run the scenarios of xfwm4_alttab_test against one xfwm4 binary. Each scenario
# gets its own X server, session bus and xfwm4.
#
# Usage: run-tests.sh <label> <xfwm4 binary> <expect> <output dir> [scenario...]
#   expect clean   every scenario passes, xfwm4 exits 0, and there is no
#                  sanitizer report and no GLib or GTK critical in its log
#   expect report  print the result of every scenario and never fail
#
# Scenarios that must fail in this arm are named in two environment variables:
#   EXPECT_UAF   AddressSanitizer reports a heap-use-after-free and xfwm4 ends
#   EXPECT_CRIT  xfwm4 survives but logs GLib or GTK criticals
# The other scenarios must be clean (with expect clean).
# XFWM4_ENV adds environment variables for xfwm4, for example LD_PRELOAD.
# The test asks xfwm4 to leave by taking over its manager selection. An xfwm4
# that does not end within 20 seconds is killed after its stack was saved to
# <prefix>-wedged-stack.txt, and shows as exit status 137.
set -u

LABEL="$1"
XFWM4="$2"
EXPECT="$3"
OUT="$4"
shift 4
SCENARIOS="${*:-multi_unmap multi_destroy multi_minimized single_last_unmap flush_over_root hovered_destroy switch switch_twice switch_reverse cancel remove_other remove_selected click_icon}"
TEST_BIN="${TEST_BIN:-/work/tests/xfwm4_alttab_test}"
SANITIZER_ENV="ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=print_stacktrace=1"
SCRATCH="$(mktemp -d /tmp/run-tests.XXXXXX)"

stop_all() {
    local p comm

    for p in /proc/[0-9]*; do
        comm="$(cat "$p/comm" 2>/dev/null)"
        case "$comm" in
            Xvfb|xfwm4|xfconfd|dbus-daemon)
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

sanitizer_reports() {
    grep -c -E 'ERROR: (Address|Leak)Sanitizer|runtime error:|SUMMARY: (Address|Undefined)Sanitizer' "$1"
}

criticals() {
    grep -c 'CRITICAL' "$1"
}

listed() {
    case " $2 " in
        *" $1 "*) return 0 ;;
    esac
    return 1
}

mkdir -p "$OUT"
{
    echo "label=$LABEL expect=$EXPECT"
    echo "xfwm4: $XFWM4"
    sha256sum "$XFWM4"
} > "$OUT/$LABEL-binaries.txt"

status=0
printf '%-18s %-18s %-5s %-5s %-5s %-5s %-6s %s\n' arm scenario test xfwm4 san crit uaf verdict
for s in $SCENARIOS; do
    prefix="$OUT/$LABEL-$s"
    stop_all
    start_session "$prefix"
    env $SANITIZER_ENV ${XFWM4_ENV:-} "$XFWM4" > "$prefix-xfwm4.log" 2>&1 &
    wm=$!
    XFWM4_PID=$wm timeout 120 env $SANITIZER_ENV "$TEST_BIN" "$s" > "$prefix-test.log" 2>&1
    test_rc=$?
    ( sleep 20; eu-stack -p "$wm" > "$prefix-wedged-stack.txt" 2>&1; kill -KILL "$wm" 2>/dev/null ) &
    watchdog=$!
    wait "$wm" 2>/dev/null
    wm_rc=$?
    kill "$watchdog" 2>/dev/null
    wait "$watchdog" 2>/dev/null
    san=$(sanitizer_reports "$prefix-xfwm4.log")
    crit=$(criticals "$prefix-xfwm4.log")
    uaf=0
    if grep -q 'ERROR: AddressSanitizer: heap-use-after-free' "$prefix-xfwm4.log"; then
        uaf=1
        grep -m1 -E '^ +#0 ' "$prefix-xfwm4.log" | sed -E 's/^ +//' > "$prefix-uaf-frame.txt"
    fi

    clean=0
    if [ "$test_rc" -eq 0 ] && [ "$wm_rc" -eq 0 ] && [ "$san" -eq 0 ] && [ "$crit" -eq 0 ]; then
        clean=1
    fi
    if listed "$s" "${EXPECT_UAF:-}"; then
        if [ "$uaf" = 1 ] && [ "$test_rc" -ne 0 ]; then
            verdict="use-after-free reproduced (expected): $(cat "$prefix-uaf-frame.txt")"
        else
            verdict="UNEXPECTED: no use-after-free"
            status=1
        fi
    elif listed "$s" "${EXPECT_CRIT:-}"; then
        if [ "$crit" -gt 0 ] && [ "$wm_rc" -eq 0 ] && [ "$uaf" = 0 ]; then
            verdict="criticals reproduced (expected)"
        else
            verdict="UNEXPECTED: no criticals"
            status=1
        fi
    elif [ "$EXPECT" = report ]; then
        [ "$clean" = 1 ] && verdict="clean" || verdict="not clean"
    elif [ "$clean" = 1 ]; then
        verdict="clean (expected)"
    else
        verdict="UNEXPECTED: not clean"
        status=1
    fi
    printf '%-18s %-18s %-5s %-5s %-5s %-5s %-6s %s\n' "$LABEL" "$s" "$test_rc" "$wm_rc" "$san" "$crit" "$uaf" "$verdict"
done
stop_all
rm -rf "$SCRATCH"
exit "$status"
