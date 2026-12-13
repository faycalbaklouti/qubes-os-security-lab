#!/bin/bash
# Rerun kit, step 2 of 3: the regression test. Exit code 0 when every call ran in
# the qube the policy resolved, 1 otherwise.
P=${P:-rvtest}
RUN="rvtest-run-$(date +%s)-$$"
echo "boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
rpm -q qubes-core-qrexec qubes-core-qrexec-dom0
sha256sum /usr/lib/python3*/site-packages/qrexec/policy/parser.py
qvm-run -q -u root --no-gui "$P-relay" "logger -t rvtest '$RUN'" < /dev/null
fail=0

check() {
    local name=$1 target=$2 arg=$3 want=$4 out
    out=$(qvm-run -q -p --no-gui "$P-work" "qrexec-client-vm $target test.Where+$arg" < /dev/null 2>&1 | tr '\n' ' ')
    if [ "${out%% *}" = "ran-in=$want" ]; then
        echo "PASS $name: $P-work -> $target, policy resolves to $want, got: $out"
    else
        echo "FAIL $name: $P-work -> $target, policy resolves to $want, got: $out"
        fail=1
    fi
}

check control-direct "$P-vault-remote" direct "$P-vault"
check redirect "$P-vault-remote" redirect "$P-drop"
check redirect-from-default @default default "$P-drop"
sleep 2
echo "transport calls the relay qube executed in this run:"
qvm-run -q -p -u root --no-gui "$P-relay" \
    "journalctl -b --no-pager -o cat | awk -v m='$RUN' 'index(\$0, m) {f = 1; next} f' | grep -o 'executed: .*QUBESRPC test.Relay[^ ]* [^ ]*'" < /dev/null | sed 's/^/  /'
[ "$fail" = 0 ] && echo "RESULT: PASS" || echo "RESULT: FAIL"
exit $fail
