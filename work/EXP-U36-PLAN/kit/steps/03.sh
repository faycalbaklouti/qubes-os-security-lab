. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh
ENVIRONMENT=${1:?usage: 03.sh A|B}
hdr "03-$ENVIRONMENT: reported power state after a shutdown that ends near shutdown_timeout"
Q=e2e-u36v-slow
T=20
STUCK=0
LAST=0

arm() {
    g $Q root "mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep $1' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service"
}

clear_state() {
    if [ "$ENVIRONMENT" = B ]; then
        qubesd_restart "$1"
    else
        locked "qubesd restart to clear the reported state of $Q" qubesd_restart "$1"
    fi
}

trial() {
    local hold=$1 t0 t1 tj dg s5 s35 lv i
    up $Q || return 1
    if [ "$hold" != 0 ]; then
        arm "$hold"
    fi
    tj=$(mark)
    t0=$(date +%s.%N)
    run qvm-shutdown --wait $Q
    t1=$(date +%s.%N)
    LAST=$(python3 -c "print(round($t1 - $t0, 2))")
    dg=no
    for i in $(seq 1 90); do
        if ! xl domid $Q > /dev/null 2>&1; then
            dg=yes
            break
        fi
        sleep 1
    done
    sleep 5
    s5=$(qvm-ls --raw-data --fields STATE $Q)
    lv=$(virsh -c xen:/// domstate $Q 2>&1 | head -1)
    sleep 30
    s35=$(qvm-ls --raw-data --fields STATE $Q)
    echo "TRIAL hold=$hold shutdown_timeout=$(qvm-prefs $Q shutdown_timeout) shutdown_call=${LAST}s xen_domain_gone=$dg libvirt=$lv state_after_5s=$s5 state_after_35s=$s35"
    if [ "$dg" = yes ] && [ "$s35" != Halted ]; then
        STUCK=$((STUCK + 1))
        echo "== state differs from Xen and libvirt after trial hold=$hold"
        run xl list
        run qvm-start $Q
        st $Q after-start-attempt
        run qvm-shutdown $Q
        st $Q after-shutdown-attempt
        run qvm-kill $Q
        st $Q after-kill-attempt
        jqd $tj "$Q|imeout|invalid domain|Halted|Shutdown|Killing"
        clear_state "trial-$hold"
        st $Q after-qubesd-restart
    elif [ "$dg" = no ]; then
        run qvm-kill $Q
    fi
}

run qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1000 $Q
echo "== 03-0: baseline, 10 shutdowns without a hold at the default shutdown_timeout"
for n in $(seq 1 10); do
    trial 0
done
BASE=$STUCK
echo "BASELINE trials with a differing state: $BASE of 10"
STUCK=0
echo "== 03-1: calibration, 5 s hold at the default shutdown_timeout"
trial 5
C=$LAST
echo "CALIBRATION a shutdown with a 5 s hold took ${C}s"
run qvm-prefs $Q shutdown_timeout $T
HOLDS=$(python3 -c "b = $T - ($C - 5); print(' '.join(str(round(b + k, 2)) for k in (-2.0, -1.5, -1.0, -0.75, -0.5, -0.25, 0.0, 0.25, 0.5)))")
echo "== 03-2: sweep with shutdown_timeout $T s, holds: $HOLDS"
for h in $HOLDS; do
    trial "$h"
    if [ "$STUCK" -ge 2 ]; then
        break
    fi
    if [ "$(qvm-ls --raw-data --fields STATE $Q)" != Halted ]; then
        echo "the qube is not Halted after this trial; the sweep stops here"
        break
    fi
done
echo "SUMMARY 03-$ENVIRONMENT: baseline_differing=$BASE/10 calibration=${C}s shutdown_timeout=${T}s sweep_differing=$STUCK"
echo "== 03-3: cleanup"
if xl domid $Q > /dev/null 2>&1; then
    run qvm-kill $Q
fi
run qvm-remove -f $Q
echo "# END 03-$ENVIRONMENT"
