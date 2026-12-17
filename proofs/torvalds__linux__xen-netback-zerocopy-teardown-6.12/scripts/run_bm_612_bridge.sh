#!/bin/bash
set -uo pipefail

B=/root/e2e/ENTRY-UPDATES-20261217-ver
KNAME=e2e-eu17v-612
KDIR=/var/lib/qubes/vm-kernels/$KNAME
N=e2e-eu17v-net
A=e2e-eu17v-a
B1=e2e-eu17v-b1
B2=e2e-eu17v-b2
OUT=$B/logs/bridge
mkdir -p "$OUT"
exec > >(tee -a "$OUT/ver612-bridge.log") 2>&1

say() { echo "[$(date -u +%T)] $*"; }
rq() { timeout "${3:-120}" qvm-run -q -u root -p --no-gui "$1" "$2"; }

BOOT=$(cat /proc/sys/kernel/random/boot_id)
CON=/var/log/xen/console/guest-$N.log

cleanup_all() {
    say "=== CLEANUP ==="
    for q in $A $B1 $B2 $N; do
        qvm-check -q "$q" 2>/dev/null || continue
        qvm-shutdown --wait --timeout 60 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null || true
    done
    for q in $A $B1 $B2 $N; do
        qvm-check -q "$q" 2>/dev/null && qvm-remove -f "$q" 2>/dev/null || true
    done
    rm -rf "$KDIR"
    left=$(qvm-ls --raw-data --fields NAME 2>/dev/null | grep -c '^e2e-eu17v-' || true)
    say "cleanup complete: leftover_qubes=$left kdir_exists=$([ -e "$KDIR" ] && echo 1 || echo 0) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
    echo "$(date -u +%FT%TZ) ENTRY-UPDATES-20261217-ver BRIDGE END: throwaway qubes $N $A $B1 $B2 and $KDIR removed (leftover=$left), no dom0 package/file/pref changed (boot_id $BOOT)" >> /root/e2e/SWAP.log
}
trap cleanup_all EXIT

echo "$(date -u +%FT%TZ) ENTRY-UPDATES-20261217-ver BRIDGE START: throwaway qubes $N $A $B1 $B2 and private VM kernel $KDIR (signed R4.3 kernel-612 6.12.122-1) for L2-bridge control test (boot_id $BOOT)" >> /root/e2e/SWAP.log

say "dom0 boot_id=$BOOT ksm_run=$(cat /sys/kernel/mm/ksm/run) panic_on_oops=$(cat /proc/sys/kernel/panic_on_oops)"

if [ ! -d "$KDIR" ]; then
    mkdir -p "$KDIR"
    cp "$B"/vmk/{vmlinuz,initramfs,default-kernelopts-common.txt,memory-hotplug-supported,modules.img} "$KDIR/"
    /usr/lib/qubes/vm-modules-genfs "$KDIR/modules.img" "6.12.122-1.qubes.fc41.x86_64" immutable=yes
    e2fsck -pDfE optimize_extents -- "$KDIR/modules.img" >/dev/null || true
    resize2fs -fM -- "$KDIR/modules.img" >/dev/null
    e2fsck -pDfE optimize_extents -- "$KDIR/modules.img" >/dev/null || true
    /usr/lib/qubes/vm-modules-genfs "$KDIR/modules.img"
    chmod 755 "$KDIR" && chmod 644 "$KDIR"/*
fi

mkq() {
    local q=$1 mem=$2
    qvm-check -q "$q" 2>/dev/null && return 0
    qvm-create -q --class AppVM --template fedora-44-xfce --label red "$q"
    qvm-prefs "$q" vcpus 2
    qvm-prefs "$q" memory "$mem"
    qvm-prefs "$q" maxmem "$mem"
}
mkq "$N" 1000
qvm-prefs "$N" provides_network True
qvm-prefs "$N" netvm ''
qvm-prefs "$N" kernel "$KNAME"
for q in $A $B1 $B2; do
    mkq "$q" 800
    qvm-prefs "$q" netvm "$N"
done
qvm-prefs "$A" mac 00:16:3e:5e:6c:10
qvm-prefs "$B1" mac 00:16:3e:5e:6c:11
qvm-prefs "$B2" mac 00:16:3e:5e:6c:12

setup_bridge() {
    rq "$N" '
ip link del br0 2>/dev/null || true
ip link add name br0 type bridge
ip link set br0 up
for v in $(ls /sys/class/net | grep "^vif"); do
    ip addr flush dev "$v" 2>/dev/null || true
    ip link set "$v" master br0 up
done
ip link show master br0
'
    rq "$B1" 'ip addr flush dev eth0; ip addr add 192.168.77.11/24 dev eth0; ip link set eth0 up; ip -br link show eth0'
    rq "$B2" 'ip addr flush dev eth0; ip addr add 192.168.77.12/24 dev eth0; ip link set eth0 up; ip -br link show eth0'
    rq "$A" 'ip addr flush dev eth0; ip addr add 192.168.77.10/24 dev eth0; ip link set eth0 up; ip -br link show eth0'
    local mac1 mac2
    mac1=$(rq "$B1" 'cat /sys/class/net/eth0/address')
    mac2=$(rq "$B2" 'cat /sys/class/net/eth0/address')
    rq "$A" "ip neigh replace 192.168.77.11 lladdr $mac1 dev eth0 nud permanent; ip neigh replace 192.168.77.12 lladdr $mac2 dev eth0 nud permanent"
    rq "$B1" 'ping -c 1 -W 2 192.168.77.10 >/dev/null 2>&1 || true'
    rq "$B2" 'ping -c 1 -W 2 192.168.77.10 >/dev/null 2>&1 || true'
    rq "$A" 'ping -c 1 -W 2 192.168.77.11 >/dev/null && ping -c 1 -W 2 192.168.77.12 >/dev/null && echo BRIDGE_PING_OK || echo BRIDGE_PING_FAIL'
}

cat > "$B/bridge_storm.sh" <<'SH'
#!/bin/bash
MAC1=$1; MAC2=$2; CYCLES=$3; BURST=$4
cfg() {
    for i in $(seq 1 300); do [ -d /sys/class/net/eth0 ] && break; sleep 0.1; done
    ip addr flush dev eth0 2>/dev/null || true
    ip addr add 192.168.77.10/24 dev eth0 2>/dev/null || true
    ip link set eth0 up 2>/dev/null || true
    ip neigh replace 192.168.77.11 lladdr "$MAC1" dev eth0 nud permanent 2>/dev/null || true
    ip neigh replace 192.168.77.12 lladdr "$MAC2" dev eth0 nud permanent 2>/dev/null || true
}
for n in $(seq 1 "$CYCLES"); do
    python3 /root/udp_burst.py 192.168.77.11 192.168.77.12 9999 "$BURST" 1400
    echo vif-0 > /sys/bus/xen/drivers/vif/unbind
    echo "cycle $n unbound"
    sleep 0.3
    echo vif-0 > /sys/bus/xen/drivers/vif/bind
    cfg
    sleep 1.5
done
echo STORM_DONE
SH

say "=== BRIDGE TEST 1: STOCK SIGNED 6.12.122-1 L2 BRIDGE KPROBE TRACE ==="
for q in $A $B1 $B2 $N; do
    qvm-shutdown --wait --timeout 60 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null || true
done
qvm-start "$N"
for q in $B1 $B2 $A; do qvm-start "$q"; done
setup_bridge
rq "$A" 'cat > /root/udp_send.py' < "$B/udp_send.py"
rq "$N" '
mount -t tracefs nodev /sys/kernel/tracing 2>/dev/null || true
cd /sys/kernel/tracing
echo 0 > events/kprobes/eu17v_zc/enable 2>/dev/null || true
echo "-:eu17v_zc" >> kprobe_events 2>/dev/null || true
echo 16384 > buffer_size_kb
echo "p:eu17v_zc xen_netback:xenvif_zerocopy_callback" >> kprobe_events
echo "stacktrace:20" > events/kprobes/eu17v_zc/trigger
echo > trace
echo 1 > events/kprobes/eu17v_zc/enable
echo 1 > tracing_on
'
rq "$A" 'python3 /root/udp_send.py 192.168.77.11 9999 5000 1400'
sleep 2
rq "$N" 'cd /sys/kernel/tracing && echo 0 > tracing_on && cat trace' > "$OUT/trace-bridge-612.txt"
ev=$(grep -c 'eu17v_zc:' "$OUT/trace-bridge-612.txt" || true)
sirq=$(grep 'eu17v_zc:' "$OUT/trace-bridge-612.txt" | awk '{print $3}' | grep -c '^..s' || true)
task=$(grep 'eu17v_zc:' "$OUT/trace-bridge-612.txt" | awk '{print $3}' | grep -vc '^..[sHh]' || true)
say "phase bridge-612: events=$ev softirq=$sirq task=$task"
grep 'eu17v_zc:' "$OUT/trace-bridge-612.txt" | awk '{print $1, $3}' | sed -E 's/-[0-9]+ / /' | sort | uniq -c | sort -rn | head -8
echo "--- first stack trace (bridge-612) ---"
grep -A15 '<stack trace>' "$OUT/trace-bridge-612.txt" | head -18

run_bridge_arm() {
    local arm=$1 ko=$2 dms=$3 usleep=$4 cycles=$5 burst=$6
    local aout=$OUT/$arm
    mkdir -p "$aout"
    say "=== BRIDGE ARM $arm (ko=$ko delay_ms=$dms use_sleep=$usleep cycles=$cycles burst=$burst) ==="
    for q in $A $B1 $B2 $N; do
        qvm-shutdown --wait --timeout 60 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null || true
    done
    local off
    off=$(stat -c %s "$CON" 2>/dev/null || echo 0)
    qvm-start "$N"
    rq "$N" 'cat > /root/nb.ko' < "$B/ko/$ko"
    rq "$N" "
uname -r
echo qube_boot_id=\$(cat /proc/sys/kernel/random/boot_id)
rmmod xen_netback 2>/dev/null || true
if [ $dms -gt 0 ]; then
  insmod /root/nb.ko ver_delay_ms=$dms ver_use_sleep=$usleep
else
  insmod /root/nb.ko
fi
lsmod | grep '^xen_netback'
"
    for q in $B1 $B2 $A; do qvm-start "$q"; done
    setup_bridge
    local mac1 mac2
    mac1=$(rq "$B1" 'cat /sys/class/net/eth0/address')
    mac2=$(rq "$B2" 'cat /sys/class/net/eth0/address')
    rq "$N" 'systemd-run --unit=eu17v-brwatch /bin/bash -c "while :; do for v in /sys/class/net/vif*; do v=\$(basename \$v); [ -e /sys/class/net/\$v/master ] || { ip addr flush dev \$v 2>/dev/null; ip link set \$v master br0 up 2>/dev/null; }; done; sleep 0.2; done"'
    rq "$A" 'cat > /root/udp_burst.py' < "$B/udp_burst.py"
    rq "$A" 'cat > /root/bridge_storm.sh' < "$B/bridge_storm.sh"
    rq "$A" "systemd-run --unit=eu17v-br-$arm /bin/bash /root/bridge_storm.sh $mac1 $mac2 $cycles $burst"

    local t0 limit
    t0=$(date +%s); limit=$((cycles * 20 + 120))
    while :; do
        sleep 5
        local dt=$(( $(date +%s) - t0 ))
        local det oops running="yes"
        qvm-check -q --running "$N" 2>/dev/null || running="no"
        det=$(tail -c +$((off + 1)) "$CON" | grep -ac 'eu17v-612: queue' || true)
        oops=$(tail -c +$((off + 1)) "$CON" | grep -acE 'Oops:|BUG: unable to handle|Kernel panic' || true)
        if [ "$running" = "no" ] || [ "$oops" -gt 0 ]; then
            say "BRIDGE ARM $arm t=${dt}s running=$running det=$det oops=$oops -> stopping"
            sleep 4
            break
        fi
        if rq "$A" "journalctl -u eu17v-br-$arm -o cat --no-pager | grep -q STORM_DONE" 30; then
            say "BRIDGE ARM $arm t=${dt}s STORM_DONE det=$det oops=$oops"
            break
        fi
        [ "$dt" -ge "$limit" ] && { say "BRIDGE ARM $arm timeout at ${dt}s"; break; }
    done

    tail -c +$((off + 1)) "$CON" > "$aout/console-net.log"
    if qvm-check -q --running "$N" 2>/dev/null; then
        rq "$N" 'grep -H . /sys/module/xen_netback/parameters/ver_* 2>/dev/null || true; dmesg | grep -E "eu17v-612|Oops|BUG:|WARNING|Call Trace" | head -30 || true' 30 > "$aout/params-and-dmesg-hits.txt" 2>&1 || true
        rq "$N" 'dmesg' 30 > "$aout/dmesg-net.txt" 2>&1 || true
        cat "$aout/params-and-dmesg-hits.txt"
    fi
    rq "$A" "journalctl -u eu17v-br-$arm -o cat --no-pager" 30 > "$aout/storm-a.txt" 2>&1 || true
    say "BRIDGE ARM $arm summary: unbound=$(grep -c unbound "$aout/storm-a.txt" || true) console_det=$(grep -ac 'eu17v-612: queue' "$aout/console-net.log" || true) console_oops=$(grep -acE 'Oops:|BUG: unable to handle|Kernel panic' "$aout/console-net.log" || true)"
    grep -aE 'eu17v-612|BUG: unable|Oops:|RIP:|__wake_up|xenvif_rx_copy_flush|xenvif_kthread_guest_rx|Kernel panic' "$aout/console-net.log" | head -30 || true
}

run_bridge_arm bridge-arm1-mdelay        ver612-widen.ko     300 0 10 25
run_bridge_arm bridge-arm1b-msleep       ver612-widen.ko     300 1 10 25
run_bridge_arm bridge-arm2-fix-mdelay    ver612-fix-widen.ko 300 0 10 25
run_bridge_arm bridge-arm3-revert-mdelay ver612-widen.ko     300 0 10 25

say "ALL_VER612_BRIDGE_ARMS_DONE"
