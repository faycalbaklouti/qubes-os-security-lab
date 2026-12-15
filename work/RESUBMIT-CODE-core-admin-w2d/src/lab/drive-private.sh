#!/bin/bash
# usage (on the lane host): drive-private.sh <26|30|all>
# Drives the private lab through its KVM host: starts each lab script
# detached, waits for its done file, and takes the wizard screenshots.
set -u
KVM="ssh -o BatchMode=yes -o ConnectTimeout=15 aws4"
dom0() {
    local t=$1
    shift
    $KVM timeout -k 5 $t /srv/e2e/w2d/dom0-ssh.sh "$@"
}
say() { echo "$(date -u +%FT%TZ) $*"; }
wait_for() {
    local f=$1 max=$2 t=0
    while [ $t -lt $max ]; do
        dom0 40 test -f /root/e2e/w2d/logs/$f 2> /dev/null && return 0
        sleep 30
        t=$((t + 45))
    done
    say "TIMEOUT waiting for $f"
    return 1
}
step() {
    local name=$1 max=$2
    shift 2
    say "start $*"
    dom0 60 bash /root/e2e/w2d/detach.sh $name "$@"
    wait_for "$name.done" $max || exit 1
    say "done $name"
}
run26() {
    say "start run-26-integ.sh"
    dom0 60 bash /root/e2e/w2d/detach.sh run-26-integ run-26-integ.sh
    wait_for 26-integ.done 7200 || exit 1
    say "done 26"
}
run30() {
    step 30-prep 900 30-arm.sh prep
    for arm in A B C; do
        step 30-$arm 4200 30-arm.sh $arm
        say "wizard, arm $arm"
        dom0 200 bash /root/e2e/w2d/30-gui.sh wizard $arm
        $KVM python3 /srv/e2e/w2d/shot.py 30-$arm-wizard-summary
        dom0 60 bash /root/e2e/w2d/30-gui.sh close $arm
    done
    step 30-cleanup 900 30-arm.sh cleanup
}
case "$1" in
26) run26 ;;
30) run30 ;;
all) run26; run30 ;;
esac
say DRIVE-DONE
