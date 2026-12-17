#!/bin/bash
set -uo pipefail

B=/root/e2e/ENTRY-UPDATES-20261217-ver
KNAME=e2e-eu17v-612
KDIR=/var/lib/qubes/vm-kernels/$KNAME
N=e2e-eu17v-net
A=e2e-eu17v-a
B1=e2e-eu17v-b1
B2=e2e-eu17v-b2
OUT=$B/logs
mkdir -p "$OUT"
exec > >(tee -a "$OUT/ver612-suite.log") 2>&1

say() { echo "[$(date -u +%T)] $*"; }
rq() { timeout "${3:-120}" qvm-run -q -u root -p --no-gui "$1" "$2"; }

BOOT=$(cat /proc/sys/kernel/random/boot_id)
CON=/var/log/xen/console/guest-$N.log

cleanup_qubes() {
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
    echo "$(date -u +%FT%TZ) ENTRY-UPDATES-20261217-ver END: throwaway qubes $N $A $B1 $B2 and $KDIR removed (leftover=$left), no dom0 package/file/pref changed (boot_id $BOOT)" >> /root/e2e/SWAP.log
}
trap cleanup_qubes EXIT

echo "$(date -u +%FT%TZ) ENTRY-UPDATES-20261217-ver START: throwaway qubes $N $A $B1 $B2 (fedora-44-xfce, no uplink) and private VM kernel $KDIR (signed R4.3 kernel-612 6.12.122-1) for LX-01 bare-metal verification; no dom0 package/file/pref changed (boot_id $BOOT)" >> /root/e2e/SWAP.log

say "dom0 boot_id=$BOOT hostname=$(hostname) kernel=$(uname -r) ksm_run=$(cat /sys/kernel/mm/ksm/run) panic_on_oops=$(cat /proc/sys/kernel/panic_on_oops)"
rpm -q xen-hypervisor kernel-qubes-vm qubes-core-dom0
xl info | grep -E '^(xen_version|xen_extra|total_memory|free_memory|nr_cpus)'
sha256sum "$B"/ko/*.ko

say "Preparing $KDIR from signed 6.12.122-1 files"
rm -rf "$KDIR" && mkdir -p "$KDIR"
cp "$B"/vmk/{vmlinuz,initramfs,default-kernelopts-common.txt,memory-hotplug-supported,modules.img} "$KDIR/"
/usr/lib/qubes/vm-modules-genfs "$KDIR/modules.img" "6.12.122-1.qubes.fc41.x86_64" immutable=yes
e2fsck -pDfE optimize_extents -- "$KDIR/modules.img" >/dev/null || true
resize2fs -fM -- "$KDIR/modules.img" >/dev/null
e2fsck -pDfE optimize_extents -- "$KDIR/modules.img" >/dev/null || true
/usr/lib/qubes/vm-modules-genfs "$KDIR/modules.img"
chmod 755 "$KDIR" && chmod 644 "$KDIR"/*
ls -lh "$KDIR"

mkq() {
    local q=$1 mem=$2
    qvm-check -q "$q" 2>/dev/null && qvm-remove -f "$q" 2>/dev/null || true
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

cat > "$B/udp_send.py" <<'PY'
import socket, sys, time
dst, port, count, size = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
payload = b'x' * size
sent = 0
t0 = time.time()
for _ in range(count):
    try:
        s.sendto(payload, (dst, port)); sent += 1
    except OSError:
        time.sleep(0.001)
print(f"sent {sent} x {size}B to {dst}:{port} in {time.time()-t0:.2f}s")
PY

cat > "$B/udp_recv.py" <<'PY'
import socket, sys, time
port, secs = int(sys.argv[1]), float(sys.argv[2])
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.bind(('0.0.0.0', port)); s.settimeout(1.0)
n = 0; end = time.time() + secs
while time.time() < end:
    try:
        s.recv(65536); n += 1
    except socket.timeout:
        pass
print(f"received {n} datagrams on port {port}")
PY

cat > "$B/udp_burst.py" <<'PY'
import socket, sys
d1, d2, port, n, sz = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
p = b'A' * sz
sent = errs = 0
for _ in range(n):
    for d in (d1, d2):
        try:
            s.sendto(p, (d, port)); sent += 1
        except OSError:
            errs += 1
print(f"sent {sent} errors {errs}")
PY

cat > "$B/storm.sh" <<'SH'
#!/bin/bash
D1=$1; D2=$2; GW=$3; MYIP=$4; CYCLES=$5; BURST=$6
cfg() {
    for i in $(seq 1 300); do [ -d /sys/class/net/eth0 ] && break; sleep 0.1; done
    ip link set eth0 up 2>/dev/null
    ip addr add "$MYIP/32" dev eth0 2>/dev/null
    ip route add "$GW" dev eth0 2>/dev/null
    ip route add default via "$GW" dev eth0 onlink 2>/dev/null
}
for n in $(seq 1 "$CYCLES"); do
    python3 /root/udp_burst.py "$D1" "$D2" 9999 "$BURST" 1400
    echo vif-0 > /sys/bus/xen/drivers/vif/unbind
    echo "cycle $n unbound"
    sleep 0.3
    echo vif-0 > /sys/bus/xen/drivers/vif/bind
    cfg
    [ -d /sys/class/net/eth0 ] || echo "cycle $n eth0 missing"
    sleep 1.5
done
echo STORM_DONE
SH

say "=== TEST 1: STOCK SIGNED 6.12.122-1 COMPLETION CONTEXT TRACE + STOCK CONTENTION STORM ==="
qvm-start "$N" || { say "FAILED to start $N on $KNAME"; exit 1; }
for q in $B1 $B2 $A; do qvm-start "$q" || { say "FAILED to start $q"; exit 1; }; done

GW=$(rq "$A" 'ip route show default' | awk '{print $3; exit}')
AIP=$(qvm-prefs "$A" ip)
B1IP=$(qvm-prefs "$B1" ip)
B2IP=$(qvm-prefs "$B2" ip)
say "net=$GW a=$AIP b1=$B1IP b2=$B2IP"

rq "$N" '
uname -r
echo "qube_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
zcat /proc/config.gz | grep -E "^CONFIG_(PREEMPT=|PREEMPT_DYNAMIC=|PREEMPT_RCU=|XEN_NETDEV_BACKEND=|PANIC_ON_OOPS=)"
cat /sys/kernel/debug/sched/preempt 2>/dev/null || true
echo "panic_on_oops=$(cat /proc/sys/kernel/panic_on_oops)"
lsmod | grep "^xen_netback"
modinfo xen_netback | grep -E "^(filename|vermagic|srcversion):"
sha256sum /lib/modules/$(uname -r)/kernel/drivers/net/xen-netback/xen-netback.ko
'

rq "$A" 'cat > /root/udp_send.py' < "$B/udp_send.py"
rq "$N" 'cat > /root/udp_recv.py' < "$B/udp_recv.py"

rq "$N" '
mount -t tracefs nodev /sys/kernel/tracing 2>/dev/null || true
cd /sys/kernel/tracing
echo 0 > events/kprobes/eu17v_zc/enable 2>/dev/null || true
echo "-:eu17v_zc" >> kprobe_events 2>/dev/null || true
echo 16384 > buffer_size_kb
echo "p:eu17v_zc xen_netback:xenvif_zerocopy_callback" >> kprobe_events
echo 1 > events/kprobes/eu17v_zc/enable
echo kprobe_ready
'

run_trace_phase() {
    local name=$1 dst=$2
    say "trace phase $name: 5000 x 1400B UDP -> $dst:9999"
    rq "$N" '
cd /sys/kernel/tracing
echo 0 > tracing_on
echo "!stacktrace" > events/kprobes/eu17v_zc/trigger 2>/dev/null || true
echo "stacktrace:20" > events/kprobes/eu17v_zc/trigger
echo > trace
echo 1 > tracing_on
'
    rq "$A" "python3 /root/udp_send.py $dst 9999 5000 1400"
    sleep 2
    rq "$N" 'cd /sys/kernel/tracing && echo 0 > tracing_on && cat trace' > "$OUT/trace-$name.txt"
    local ev sirq task
    ev=$(grep -c 'eu17v_zc:' "$OUT/trace-$name.txt" || true)
    sirq=$(grep 'eu17v_zc:' "$OUT/trace-$name.txt" | awk '{print $3}' | grep -c '^..s' || true)
    task=$(grep 'eu17v_zc:' "$OUT/trace-$name.txt" | awk '{print $3}' | grep -vc '^..[sHh]' || true)
    say "phase $name: events=$ev softirq=$sirq task=$task"
    grep 'eu17v_zc:' "$OUT/trace-$name.txt" | awk '{print $1, $3}' | sed -E 's/-[0-9]+ / /' | sort | uniq -c | sort -rn | head -8
    echo "--- first stack trace ($name) ---"
    grep -A15 '<stack trace>' "$OUT/trace-$name.txt" | head -18
}

rq "$N" "nft add rule ip qubes custom-input ip saddr $AIP udp dport 9999 accept; systemd-run --unit=eu17v-recv /usr/bin/python3 /root/udp_recv.py 9999 25"
run_trace_phase local "$GW"
run_trace_phase fwd-default "$B1IP"
rq "$N" "nft add rule ip qubes custom-forward ip saddr $AIP ip daddr $B1IP accept; nft add rule ip qubes custom-forward ip saddr $AIP ip daddr $B2IP accept; nft list chain ip qubes custom-forward"
run_trace_phase fwd-allowed "$B1IP"

rq "$N" 'cd /sys/kernel/tracing && echo 0 > events/kprobes/eu17v_zc/enable && echo "!stacktrace" > events/kprobes/eu17v_zc/trigger 2>/dev/null || true; echo "-:eu17v_zc" >> kprobe_events 2>/dev/null || true'

say "=== STOCK CONTENTION STORM (unmodified 6.12.122-1, 30 cycles + 4 CPU hogs) ==="
OFF=$(stat -c %s "$CON" 2>/dev/null || echo 0)
rq "$A" 'cat > /root/udp_burst.py' < "$B/udp_burst.py"
rq "$A" 'cat > /root/storm.sh' < "$B/storm.sh"
rq "$N" 'for i in 1 2 3 4; do systemd-run --unit=eu17v-hog-$i /bin/bash -c "while :; do :; done"; done'
rq "$A" "systemd-run --unit=eu17v-stock-storm /bin/bash /root/storm.sh $B1IP $B2IP $GW $AIP 30 25"
for _ in $(seq 1 40); do
    sleep 5
    rq "$A" 'journalctl -u eu17v-stock-storm -o cat --no-pager | grep -q STORM_DONE' 30 && break
    qvm-check -q --running "$N" 2>/dev/null || break
done
rq "$N" 'for i in 1 2 3 4; do systemctl stop eu17v-hog-$i 2>/dev/null || true; done' 30 || true
tail -c +$((OFF + 1)) "$CON" > "$OUT/console-stock-storm.log"
rq "$A" 'journalctl -u eu17v-stock-storm -o cat --no-pager' > "$OUT/stock-storm.txt" 2>&1 || true
say "stock storm: unbound=$(grep -c unbound "$OUT/stock-storm.txt" || true) oops=$(grep -acE 'Oops|BUG:|Kernel panic' "$OUT/console-stock-storm.log" || true) net_running=$(qvm-check -q --running "$N" && echo yes || echo no)"
grep -E 'sent |STORM_DONE' "$OUT/stock-storm.txt" | sort | uniq -c | head

run_arm() {
    local arm=$1 ko=$2 dms=$3 usleep=$4 cycles=$5 burst=$6
    local aout=$OUT/$arm
    mkdir -p "$aout"
    say "=== ARM $arm (ko=$ko delay_ms=$dms use_sleep=$usleep cycles=$cycles burst=$burst) ==="
    for q in $A $B1 $B2 $N; do
        qvm-shutdown --wait --timeout 60 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null || true
    done
    local off
    off=$(stat -c %s "$CON" 2>/dev/null || echo 0)
    qvm-start "$N" || { say "ARM $arm: start $N failed"; return 1; }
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
grep -H . /sys/module/xen_netback/parameters/ver_* 2>/dev/null || true
"
    for q in $B1 $B2 $A; do qvm-start "$q" || { say "ARM $arm: start $q failed"; return 1; }; done
    local gw aip b1ip b2ip
    aip=$(qvm-prefs "$A" ip); b1ip=$(qvm-prefs "$B1" ip); b2ip=$(qvm-prefs "$B2" ip)
    gw=$(rq "$A" 'ip route show default' | awk '{print $3; exit}')
    rq "$N" "nft add rule ip qubes custom-forward ip saddr $aip ip daddr $b1ip accept; nft add rule ip qubes custom-forward ip saddr $aip ip daddr $b2ip accept"
    rq "$A" 'cat > /root/udp_burst.py' < "$B/udp_burst.py"
    rq "$A" 'cat > /root/storm.sh' < "$B/storm.sh"
    rq "$A" "systemd-run --unit=eu17v-arm-$arm /bin/bash /root/storm.sh $b1ip $b2ip $gw $aip $cycles $burst"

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
            say "ARM $arm t=${dt}s running=$running det=$det oops=$oops -> stopping"
            sleep 4
            break
        fi
        if rq "$A" "journalctl -u eu17v-arm-$arm -o cat --no-pager | grep -q STORM_DONE" 30; then
            say "ARM $arm t=${dt}s STORM_DONE det=$det oops=$oops"
            break
        fi
        [ "$dt" -ge "$limit" ] && { say "ARM $arm timeout at ${dt}s"; break; }
    done

    tail -c +$((off + 1)) "$CON" > "$aout/console-net.log"
    if qvm-check -q --running "$N" 2>/dev/null; then
        rq "$N" 'grep -H . /sys/module/xen_netback/parameters/ver_* 2>/dev/null || true; dmesg | grep -E "eu17v-612|Oops|BUG:|WARNING|Call Trace" | head -30 || true' 30 > "$aout/params-and-dmesg-hits.txt" 2>&1 || true
        rq "$N" 'dmesg' 30 > "$aout/dmesg-net.txt" 2>&1 || true
        cat "$aout/params-and-dmesg-hits.txt"
    fi
    rq "$A" "journalctl -u eu17v-arm-$arm -o cat --no-pager" 30 > "$aout/storm-a.txt" 2>&1 || true
    say "ARM $arm summary: unbound=$(grep -c unbound "$aout/storm-a.txt" || true) console_det=$(grep -ac 'eu17v-612: queue' "$aout/console-net.log" || true) console_oops=$(grep -acE 'Oops:|BUG: unable to handle|Kernel panic' "$aout/console-net.log" || true)"
    grep -aE 'eu17v-612|BUG: unable|Oops:|RIP:|__wake_up|xenvif_rx_copy_flush|xenvif_kthread_guest_rx|Kernel panic' "$aout/console-net.log" | head -30 || true
    grep -E 'sent |STORM_DONE' "$aout/storm-a.txt" | sort | uniq -c | head || true
}

run_arm ver612-arm1-mdelay        ver612-widen.ko     300 0 10 25
run_arm ver612-arm1b-msleep       ver612-widen.ko     300 1 10 25
run_arm ver612-arm2-fix-mdelay    ver612-fix-widen.ko 300 0 10 25
run_arm ver612-arm3-revert-mdelay ver612-widen.ko     300 0 10 25
run_arm ver612-arm4-fix-only      ver612-fix-only.ko    0 0 30 25

say "ALL_VER612_ARMS_DONE"
