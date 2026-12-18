#!/bin/bash
# dom0: the end-to-end set, one window.sh window per run, in this order:
# 7.3.9-1 and 7.3.9-104 interleaved (5 each), 6.18.66-2 (5), misc.py's
# test_020_custom_persist on head and base, and a teardown check that
# destroys the mapping qube 20 s into the load. Stops when qubesd doesn't
# come back after a window. Started detached with systemd-run.
set -u
D=/root/gnttab-integ
T=qubes.tests.integ.misc/TC_06_AnyOS_Misc/test_020_free_grants_still_mapped
P=qubes.tests.integ.misc/TC_06_AppVM_fedora-44-xfce/test_020_custom_persist
run() {
    if [ -e "$D/STOP" ]; then
        echo "$(date -u +%T) STOP file found before $3"
        exit 2
    fi
    for attempt in 1 2 3 4 5 6; do
        bash "$D/kit/window.sh" "$1" "$2" "$D/logs/$3" "$4" ${5:-} > "$D/logs/$3.window.out" 2>&1
        rc=$?
        [ $rc -ne 3 ] && break
        echo "$(date -u +%T) $3 not quiet (attempt $attempt), waiting"
        sleep 60
    done
    result=$(grep -E '^(OK|FAILED)' "$D/logs/$3/runner.out" 2> /dev/null | tail -n 1)
    echo "$(date -u +%T) $3: $result $(grep '^left:' "$D/logs/$3/run.log" 2> /dev/null)"
    if [ -z "$result" ] || ! grep -q '^left: domains 0 libvirt 0 volumes 0 qrexec-client 0$' "$D/logs/$3/run.log" || grep -qE '^runner rc=(124|125|137)$' "$D/logs/$3/run.log"; then
        echo "$(date -u +%T) $3 ran no test, left test qubes behind or timed out, stopping the set"
        exit 1
    fi
    if ! systemctl is-active -q qubesd; then
        systemctl start qubesd
        echo "$(date -u +%T) qubesd was not active after $3, started it, stopping the set"
        exit 1
    fi
}
sha256sum -c "$D/kit/expected.sha256" || { echo "test files differ from the commit"; exit 1; }
for i in 1 2 3 4 5; do
    run 7.3.9-1.fc41 "$T" "c739-$i" head
    run 7.3.9-104.fc41 "$T" "cfix-$i" head
done
for i in 1 2 3 4 5; do
    run 6.18.66-2.fc41 "$T" "c618-$i" head
done
run 6.18.66-2.fc41 "$P" reg-head-020 head
run 6.18.66-2.fc41 "$P" reg-base-020 base
run 7.3.9-104.fc41 "$T" teardown-fix head 20
echo RUNSET_DONE
