#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 <staging|qubes> <base|fixA|fixB|fixB2|fixAB>" >&2
    exit 2
fi

TREE="$1"
VARIANT="$2"

W="/tmp/libxl-harness"
OUT="$W/out/$TREE-$VARIANT"
BIN="$OUT/h-test"
LOGDIR="$OUT/logs"

if [ ! -x "$BIN" ]; then
    echo "run-tests.sh: missing executable $BIN (run build.sh first)" >&2
    exit 2
fi

mkdir -p "$LOGDIR"

export ASAN_OPTIONS="detect_leaks=0:halt_on_error=1"

FAILURES=0

printf '%-56s | %-6s | %s\n' "scenario" "result" "reason"
printf '%-56s-+-%-6s-+-%s\n' "--------------------------------------------------------" "------" "----------------------------------------"

run_one() {
    label="$1"
    shift
    log="$LOGDIR/$label.log"

    set +e
    timeout 60 "$BIN" "$@" --label "$label" >"$log" 2>&1
    rc=$?
    set -e

    if [ "$rc" -eq 0 ] && grep -q "^SCENARIO $label: PASS$" "$log"; then
        printf '%-56s | %-6s | %s\n' "$label" "PASS" "ok"
        return 0
    fi

    FAILURES=$((FAILURES + 1))
    reason=""
    if [ "$rc" -eq 124 ]; then
        reason="timeout/hang (exit 124)"
    elif grep -q "ERROR: AddressSanitizer:" "$log"; then
        asan_line=$(grep -m1 "ERROR: AddressSanitizer:" "$log" | sed 's/.*ERROR: AddressSanitizer: //')
        inv_line=$(grep -m1 "^KEY etimes_violation_first " "$log" | sed 's/^KEY etimes_violation_first //' || true)
        if [ -n "$inv_line" ]; then
            reason="ASan: $asan_line [inv: $inv_line]"
        else
            reason="ASan: $asan_line"
        fi
    elif grep -q "runtime error:" "$log"; then
        ub_line=$(grep -m1 "runtime error:" "$log")
        reason="UBSan: $ub_line"
    elif grep -q "UNEXPECTED_STUB_CALL:" "$log"; then
        reason=$(grep -m1 "UNEXPECTED_STUB_CALL:" "$log")
    elif grep -q "^SCENARIO $label: FAIL " "$log"; then
        reason=$(grep -m1 "^SCENARIO $label: FAIL " "$log" | sed "s/^SCENARIO $label: FAIL //")
    else
        reason="exit=$rc (see $log)"
    fi

    printf '%-56s | %-6s | %s\n' "$label" "FAIL" "$reason"
    return 0
}

run_one "qmp-once-after-eof" qmp-once-after-eof
run_one "qmp-multi-command-reuse" qmp-multi-command-reuse
run_one "qmp-error-while-pending" qmp-error-while-pending
run_one "qmp-error-reply-then-garbage" qmp-error-reply-then-garbage
run_one "pci-add-device-add-error-then-eof" pci-add-device-add-error-then-eof --eof-delay-ms 500
run_one "pci-add-device-add-error-then-eof-eof1500" pci-add-device-add-error-then-eof --eof-delay-ms 1500
run_one "pci-add-device-add-error-then-eof-empty-stub" pci-add-device-add-error-then-eof --eof-delay-ms 500 --empty-stub
run_one "pci-add-device-add-eof-and-fail" pci-add-device-add-eof-and-fail --eof-delay-ms 500
run_one "pci-add-device-add-eof-and-fail-empty-stub" pci-add-device-add-eof-and-fail --eof-delay-ms 500 --empty-stub
run_one "stubdom-leak-guest-stage-fails" stubdom-leak-guest-stage-fails
run_one "stubdom-leak-guest-stage-fails-empty-stub" stubdom-leak-guest-stage-fails --empty-stub
run_one "stubdom-leak-multifunction-guest-stage-fails" stubdom-leak-multifunction-guest-stage-fails
run_one "stubdom-leak-multifunction-guest-stage-fails-empty-stub" stubdom-leak-multifunction-guest-stage-fails --empty-stub
run_one "stubdom-leak-wait-timeout" stubdom-leak-wait-timeout
run_one "stubdom-leak-wait-timeout-empty-stub" stubdom-leak-wait-timeout --empty-stub
run_one "stubdom-add-success-regression" stubdom-add-success-regression
run_one "stubdom-add-success-regression-empty-stub" stubdom-add-success-regression --empty-stub
run_one "stubdom-add-success-multifunction-regression" stubdom-add-success-multifunction-regression
run_one "stubdom-add-success-multifunction-regression-empty-stub" stubdom-add-success-multifunction-regression --empty-stub
run_one "stubdom-early-failure-untouched" stubdom-early-failure-untouched
run_one "stubdom-early-failure-untouched-empty-stub" stubdom-early-failure-untouched --empty-stub
run_one "stubdom-guest-assign-fails" stubdom-guest-assign-fails
run_one "stubdom-guest-assign-fails-empty-stub" stubdom-guest-assign-fails --empty-stub

echo ""
echo "Summary ($TREE-$VARIANT): $FAILURES failure(s); logs in $LOGDIR"
if [ "$FAILURES" -ne 0 ]; then
    exit 1
fi
exit 0
