#!/bin/bash
# Shared helpers for the harnesses. Every harness prints one
# "PASS <id> <what>" or "FAIL <id> <what>" line per check and exits 1
# if any check failed.

HARNESS_FAILED=0

pass() { echo "PASS $1 $2"; }
fail() { echo "FAIL $1 $2"; HARNESS_FAILED=1; }

# check ID DESCRIPTION CMD...: PASS when CMD exits 0, FAIL otherwise.
check() {
    local id=$1 what=$2
    shift 2
    if "$@" > /dev/null 2>&1; then pass "$id" "$what"; else fail "$id" "$what"; fi
}

finish() { exit "$HARNESS_FAILED"; }
