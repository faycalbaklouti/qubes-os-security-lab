#!/bin/bash
set -u
W=/srv/e2e/w2d
LOGS=/root/e2e/w2d/logs
echo $$ > $W/drive.pid

dom0() {
    local t=$1
    shift
    timeout -k 5 "$t" $W/dom0-ssh.sh "$@"
}

say() { echo "$(date -u +%FT%TZ) $*"; }

sync_logs() {
    mkdir -p $W/lablogs
    if dom0 120 "tar cf - -C $LOGS ." | tar xf - -C $W/lablogs 2> /dev/null; then
        say "logs copied"
    else
        say "log copy incomplete"
    fi
}

wait_for() {
    local label=$1 max=$2 cond=$3 t0 st
    t0=$(date +%s)
    while [ $(($(date +%s) - t0)) -lt "$max" ]; do
        st=$(dom0 45 "if $cond; then echo STEP-DONE; else ls -t $LOGS | head -1; fi" 2> /dev/null | tail -1)
        if [ "$st" = STEP-DONE ]; then
            sync_logs
            say "done $label"
            return 0
        fi
        say "waiting for $label, newest log: ${st:-no answer}"
        sleep 45
    done
    sync_logs
    say "TIMEOUT waiting for $label"
    return 1
}

start() {
    local n=$1 i rc
    shift
    for i in 1 2 3 4 5 6; do
        dom0 30 test -f $LOGS/$n.nohup
        rc=$?
        if [ $rc = 0 ]; then
            say "started $*"
            return 0
        fi
        [ $rc = 1 ] && dom0 60 bash /root/e2e/w2d/detach.sh "$n" "$@" > /dev/null
        sleep 6
    done
    say "FAILED to start $*"
    return 1
}

run26c() {
    start 26c integ.sh stock-again-2 test_020_restore_missing_template || return 1
    wait_for 26c 3300 "grep -q 'integration test, stock-again-2, done' $LOGS/26-integ-stock-again-2.log 2>/dev/null"
}

run30() {
    local arm
    mkdir -p $W/shots
    start 30-prep 30-arm.sh prep || return 1
    wait_for 30-prep 1500 "test -f $LOGS/30-prep.done" || return 1
    for arm in A B C; do
        start 30-$arm 30-arm.sh $arm || return 1
        wait_for 30-$arm 6000 "test -f $LOGS/30-$arm.done" || return 1
        dom0 300 bash /root/e2e/w2d/30-gui.sh wizard $arm > $W/shots/30-$arm-wizard.log 2>&1
        say "wizard exit $? arm $arm"
        python3 $W/shot.py 30-$arm-wizard-summary >> $W/shots/30-$arm-wizard.log 2>&1
        dom0 90 bash /root/e2e/w2d/30-gui.sh close $arm >> $W/shots/30-$arm-wizard.log 2>&1
        say "shot taken arm $arm"
    done
    start 30-cleanup 30-arm.sh cleanup || return 1
    wait_for 30-cleanup 1500 "test -f $LOGS/30-cleanup.done"
}

for s in "$@"; do
    case "$s" in
    26c) run26c || { say "STOPPED at 26c"; break; } ;;
    30) run30 || { say "STOPPED at 30"; break; } ;;
    esac
done
say DRIVE-DONE
rm -f $W/drive.pid
