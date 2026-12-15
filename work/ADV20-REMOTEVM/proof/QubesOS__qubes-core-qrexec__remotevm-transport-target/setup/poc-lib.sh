#!/bin/bash
# Helpers for the ADV20-REMOTEVM live checks. Source this file in dom0.
# Each case prints the command, its output and exit code, the policy daemon's
# decision lines, and the transport call the relay qube executed.

RELAY=${RELAY:-a20-relay}

header() {
    echo "boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
    rpm -q qubes-core-qrexec qubes-core-qrexec-dom0 qubes-core-dom0
    sha256sum /usr/lib/python3*/site-packages/qrexec/policy/parser.py
    echo
}

mark() {
    logger -t adv20 "ADV20 CASE $1 BEGIN"
    qvm-run -q -u root --no-gui "$RELAY" "logger -t adv20 'ADV20 CASE $1 BEGIN'" < /dev/null
}

show_logs() {
    sleep 1
    echo "  dom0 policy daemon:"
    journalctl -b --no-pager -o cat \
        | awk -v m="ADV20 CASE $1 BEGIN" 'index($0, m) {buf = ""; f = 1; next} f {buf = buf $0 "\n"} END {printf "%s", buf}' \
        | grep -E '^qrexec: ' | sed 's/^/    /'
    echo "  relay qube executed:"
    qvm-run -q -p -u root --no-gui "$RELAY" \
        "journalctl -b --no-pager -o cat | awk -v m='ADV20 CASE $1 BEGIN' 'index(\$0, m) {buf = \"\"; f = 1; next} f {buf = buf \$0 \"\\n\"} END {printf \"%s\", buf}' | grep -o 'executed: .*QUBESRPC [^ ]* [^ ]*' | grep -E 'QUBESRPC (test\\.Relay|qubesair\\.SSHProxy)' || echo '(no transport call)'" \
        < /dev/null | sed 's/^/    /'
    echo
}

# run_case LABEL SOURCE-QUBE COMMAND...   (COMMAND runs inside SOURCE-QUBE as user)
run_case() {
    local label=$1 src=$2
    shift 2
    mark "$label"
    echo "### $label"
    echo "  [$src]\$ $*"
    qvm-run -q -p --no-gui "$src" "$*; echo \"exit code \$?\"" < /dev/null 2>&1 | sed 's/^/    /'
    show_logs "$label"
}
