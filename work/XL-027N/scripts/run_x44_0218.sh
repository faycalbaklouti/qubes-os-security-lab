#!/usr/bin/env bash
set -euo pipefail

TAG="${1:-r44}"
OUT="/root/out-x44-0218-${TAG}"
rm -rf "$OUT"
mkdir -p "$OUT" /run/xen-hotplug /mnt/drv-out

echo "=== Host/Env ($TAG) ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E '^(xen_version|virt_caps|build_id|cc_compiler)'
valgrind --version

LOOP_RO=""
LOOP_OUT=""
OUT_IMG="/root/drv-out-${TAG}.img"

cleanup() {
    xl destroy xl027n-cli 2>/dev/null || true
    xl destroy xl027n-drv 2>/dev/null || true
    umount /mnt/drv-out 2>/dev/null || true
    [ -n "$LOOP_OUT" ] && losetup -d "$LOOP_OUT" 2>/dev/null || true
    [ -n "$LOOP_RO" ] && losetup -d "$LOOP_RO" 2>/dev/null || true
    rm -f "$OUT_IMG"
}
trap cleanup EXIT

rm -f "$OUT_IMG"
truncate -s 64M "$OUT_IMG"
mkfs.ext4 -q -F "$OUT_IMG"

LOOP_RO=$(losetup -f --show /root/pvguest.img)
LOOP_OUT=$(losetup -f --show "$OUT_IMG")

cat >/root/xl027n-drv.cfg <<CFG
name="xl027n-drv"
type="pv"
vcpus=2
memory=768
driver_domain=1
kernel="/boot/vmlinuz-6.12.122+deb13-amd64"
ramdisk="/boot/initrd.img-6.12.122+deb13-amd64"
extra="console=hvc0 root=/dev/xvda ro init=/xl027n-init"
disk=[
    "format=raw,vdev=xvda,access=ro,backendtype=phy,target=${LOOP_RO}",
    "format=raw,vdev=xvdb,access=rw,backendtype=phy,target=${LOOP_OUT}"
]
on_reboot="destroy"
CFG

cat >/root/xl027n-cli.cfg <<CFG
name="xl027n-cli"
type="pv"
vcpus=1
memory=256
kernel="/boot/vmlinuz-6.12.122+deb13-amd64"
ramdisk="/boot/initrd.img-6.12.122+deb13-amd64"
extra="console=hvc0 root=/dev/xvda ro init=/xl027n-init"
disk=["format=raw,vdev=xvda,access=ro,backendtype=phy,target=${LOOP_RO}"]
vif=["bridge=xenbr0,backend=xl027n-drv"]
on_reboot="destroy"
CFG

wait_ready() {
    local name="$1"
    for _ in $(seq 1 80); do
        if grep -q "XL027N-PV-READY" "/var/log/xen/console/guest-${name}.log" 2>/dev/null; then
            return 0
        fi
        sleep 0.25
    done
    echo "TIMEOUT waiting for $name" >&2
    return 1
}

SEQ_DRV=0
run_drv() {
    local cmd="$1"
    local b64
    b64=$(printf '%s' "$cmd" | base64 -w0)
    SEQ_DRV=$((SEQ_DRV + 1))
    xenstore-write "/local/domain/$DRV_DOMID/data/cmd" "echo $b64 | base64 -d | bash"
    xenstore-write "/local/domain/$DRV_DOMID/data/seq" "$SEQ_DRV"
    for _ in $(seq 1 600); do
        local done_val
        done_val=$(xenstore-read "/local/domain/$DRV_DOMID/data/done" 2>/dev/null || true)
        if [[ "$done_val" == "${SEQ_DRV}:"* ]]; then
            return 0
        fi
        sleep 0.2
    done
    echo "TIMEOUT waiting for drv seq=$SEQ_DRV" >&2
    return 1
}

SEQ_CLI=0
run_cli() {
    local cmd="$1"
    local b64
    b64=$(printf '%s' "$cmd" | base64 -w0)
    SEQ_CLI=$((SEQ_CLI + 1))
    xenstore-write "/local/domain/$CLI_DOMID/data/cmd" "echo $b64 | base64 -d | bash"
    xenstore-write "/local/domain/$CLI_DOMID/data/seq" "$SEQ_CLI"
    for _ in $(seq 1 600); do
        local done_val
        done_val=$(xenstore-read "/local/domain/$CLI_DOMID/data/done" 2>/dev/null || true)
        if [[ "$done_val" == "${SEQ_CLI}:"* ]]; then
            return 0
        fi
        sleep 0.2
    done
    echo "TIMEOUT waiting for cli seq=$SEQ_CLI" >&2
    return 1
}

rm -f /var/log/xen/console/guest-xl027n-drv.log
xl create -e /root/xl027n-drv.cfg
DRV_DOMID=$(xl domid xl027n-drv)
wait_ready xl027n-drv
echo "Driver domain ready: domid=$DRV_DOMID"

run_drv '
mkdir -p /tmp/out
mount /dev/xvdb /tmp/out
ip link add xenbr0 type bridge
ip link set xenbr0 up
echo "drv_domid=$(xenstore-read domid) ksm=$(cat /sys/kernel/mm/ksm/run) kernel=$(uname -r)" >/tmp/out/drv-info.txt
xenstore-read /libxl/0/dm-version >>/tmp/out/drv-info.txt 2>&1 || true
'

echo "=== PART A: X44-0218-02 (Valgrind xl devd on normal attach + client detach/shutdown, 3 runs) ==="
for run in 1 2 3; do
    echo "--- X44-0218-02 Run $run ($TAG) ---"
    run_drv "
pkill -9 valgrind 2>/dev/null || true
pkill -9 xl 2>/dev/null || true
rm -f /tmp/out/vg-0218-02-run${run}.log /tmp/out/devd-0218-02-run${run}.log
nohup valgrind --tool=memcheck --track-origins=yes --num-callers=20 \
    --log-file=/tmp/out/vg-0218-02-run${run}.log \
    /usr/sbin/xl -vvv devd -F >/tmp/out/devd-0218-02-run${run}.log 2>&1 </dev/null &
echo \$! >/tmp/vg.pid
sleep 3
"
    rm -f /var/log/xen/console/guest-xl027n-cli.log
    SEQ_CLI=0
    xl create -e /root/xl027n-cli.cfg
    CLI_DOMID=$(xl domid xl027n-cli)
    wait_ready xl027n-cli

    for _ in $(seq 1 40); do
        ST=$(xenstore-read "/local/domain/$DRV_DOMID/backend/vif/$CLI_DOMID/0/state" 2>/dev/null || true)
        [ "$ST" = "4" ] && break
        sleep 0.25
    done
    BE_ST=$(xenstore-read "/local/domain/$DRV_DOMID/backend/vif/$CLI_DOMID/0/state" 2>/dev/null || true)
    FE_ST=$(xenstore-read "/local/domain/$CLI_DOMID/device/vif/0/state" 2>/dev/null || true)
    echo "Run $run normal attach: cli=$CLI_DOMID backend_state=$BE_ST frontend_state=$FE_ST"

    run_drv "
echo \"[before-detach run=${run}]\" >>/tmp/out/normal-check-0218-02.txt
ip -o link show vif${CLI_DOMID}.0 >>/tmp/out/normal-check-0218-02.txt 2>&1 || true
grep -c 'Invalid ' /tmp/out/vg-0218-02-run${run}.log >>/tmp/out/normal-check-0218-02.txt 2>&1 || true
"

    xl network-detach xl027n-cli 0 >"$OUT/dom0-detach-run${run}.log" 2>&1 || true
    echo "Run $run dom0 network-detach output: $(cat "$OUT/dom0-detach-run${run}.log" | tr '\n' ' ')"
    xl destroy xl027n-cli 2>/dev/null || true
    sleep 2

    run_drv "
kill -INT \$(cat /tmp/vg.pid) 2>/dev/null || true
sleep 1
kill -9 \$(cat /tmp/vg.pid) 2>/dev/null || true
sync
"
done

echo "=== PART A2: X44-0218-02 stock uninstrumented xl devd (10 attach/detach cycles) ==="
run_drv '
pkill -9 xl 2>/dev/null || true
nohup /usr/sbin/xl -vvv devd -F >/tmp/out/devd-stock-cycles.log 2>&1 </dev/null &
echo $! >/tmp/devd_stock.pid
sleep 1
'
for cyc in $(seq 1 10); do
    rm -f /var/log/xen/console/guest-xl027n-cli.log
    xl create -e /root/xl027n-cli.cfg
    CLI_DOMID=$(xl domid xl027n-cli)
    wait_ready xl027n-cli
    for _ in $(seq 1 20); do
        [ "$(xenstore-read "/local/domain/$DRV_DOMID/backend/vif/$CLI_DOMID/0/state" 2>/dev/null || true)" = "4" ] && break
        sleep 0.2
    done
    xl destroy xl027n-cli
    sleep 1
done
run_drv '
PID=$(cat /tmp/devd_stock.pid)
if kill -0 "$PID" 2>/dev/null; then
    echo "stock_devd_after_10_cycles=alive pid=$PID" >/tmp/out/stock-cycles-summary.txt
    grep -E "^(VmRSS|VmData|VmSize):" "/proc/$PID/status" >>/tmp/out/stock-cycles-summary.txt
else
    echo "stock_devd_after_10_cycles=DEAD pid=$PID" >/tmp/out/stock-cycles-summary.txt
fi
kill -TERM "$PID" 2>/dev/null || true
sleep 0.5
sync
'

echo "=== PART B: X44-0218-01 (xl devd nested_ao leak from unprivileged client state loop, 3 runs) ==="
for run in 1 2 3; do
    echo "--- X44-0218-01 Run $run ($TAG) ---"
    run_drv "
pkill -9 xl 2>/dev/null || true
rm -f /tmp/out/devd-0218-01-run${run}.log /tmp/out/rss-0218-01-run${run}.txt /tmp/out/watch-0218-01-run${run}.log
nohup /usr/sbin/xl devd -F >/tmp/out/devd-0218-01-run${run}.log 2>&1 </dev/null &
echo \$! >/tmp/devd.pid
sleep 1
"
    rm -f /var/log/xen/console/guest-xl027n-cli.log
    SEQ_CLI=0
    xl create -e /root/xl027n-cli.cfg
    CLI_DOMID=$(xl domid xl027n-cli)
    wait_ready xl027n-cli
    for _ in $(seq 1 40); do
        [ "$(xenstore-read "/local/domain/$DRV_DOMID/backend/vif/$CLI_DOMID/0/state" 2>/dev/null || true)" = "4" ] && break
        sleep 0.25
    done

    run_drv "
PID=\$(cat /tmp/devd.pid)
BE=/local/domain/${DRV_DOMID}/backend/vif/${CLI_DOMID}/0
echo \"baseline online=\$(xenstore-read \$BE/online) state=\$(xenstore-read \$BE/state) \$(grep '^VmRSS:' /proc/\$PID/status) \$(grep '^VmData:' /proc/\$PID/status)\" >/tmp/out/rss-0218-01-run${run}.txt
nohup xenstore-watch \"\$BE/state\" >/tmp/xs-watch.log 2>&1 </dev/null &
echo \$! >/tmp/watch.pid
"

    for step in 1 2 3 4; do
        run_cli "
python3 - <<'PY'
import ctypes, time, subprocess
lib = ctypes.CDLL('libxenstore.so.4')
lib.xs_open.restype = ctypes.c_void_p
lib.xs_write.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_char_p, ctypes.c_char_p, ctypes.c_uint]
lib.xs_write.restype = ctypes.c_bool
h = lib.xs_open(0)
d = subprocess.check_output(['xenstore-read', 'domid']).decode().strip()
path = f'/local/domain/{d}/device/vif/0/state'.encode()
t0 = time.monotonic()
for _ in range(250):
    for st in (b'5', b'6', b'1', b'4'):
        lib.xs_write(h, 0, path, st, len(st))
        time.sleep(0.001)
dt = time.monotonic() - t0
print(f'cli_step_done rounds=250 writes=1000 dt={dt:.2f}s')
lib.xs_close(h)
PY
"
        run_drv "
PID=\$(cat /tmp/devd.pid)
BE=/local/domain/${DRV_DOMID}/backend/vif/${CLI_DOMID}/0
EVS=\$(wc -l </tmp/xs-watch.log 2>/dev/null || echo 0)
echo \"after_step_${step} (rounds=$((step*250))) watch_events=\$EVS online=\$(xenstore-read \$BE/online) state=\$(xenstore-read \$BE/state) \$(grep '^VmRSS:' /proc/\$PID/status) \$(grep '^VmData:' /proc/\$PID/status)\" >>/tmp/out/rss-0218-01-run${run}.txt
"
    done

    sleep 3
    run_drv "
PID=\$(cat /tmp/devd.pid)
EVS=\$(wc -l </tmp/xs-watch.log 2>/dev/null || echo 0)
echo \"after_idle_3s watch_events=\$EVS \$(grep '^VmRSS:' /proc/\$PID/status) \$(grep '^VmData:' /proc/\$PID/status)\" >>/tmp/out/rss-0218-01-run${run}.txt
head -n 20 /tmp/xs-watch.log >/tmp/out/watch-0218-01-run${run}.log
echo \"total_watch_lines=\$EVS\" >>/tmp/out/watch-0218-01-run${run}.log
kill \$(cat /tmp/watch.pid) 2>/dev/null || true
"

    xl destroy xl027n-cli
    sleep 3
    run_drv "
PID=\$(cat /tmp/devd.pid)
echo \"after_client_shutdown \$(grep '^VmRSS:' /proc/\$PID/status) \$(grep '^VmData:' /proc/\$PID/status)\" >>/tmp/out/rss-0218-01-run${run}.txt
kill -TERM \$PID 2>/dev/null || true
sleep 0.5
sync
"
done

echo "=== PART B2: X44-0218-01 Valgrind leak-check attribution ==="
run_drv '
pkill -9 valgrind 2>/dev/null || true
pkill -9 xl 2>/dev/null || true
rm -f /tmp/out/vg-0218-01-leak.log /tmp/out/devd-0218-01-leak.log
nohup valgrind --tool=memcheck --leak-check=full --show-leak-kinds=definite --num-callers=20 \
    --log-file=/tmp/out/vg-0218-01-leak.log \
    /usr/sbin/xl devd -F >/tmp/out/devd-0218-01-leak.log 2>&1 </dev/null &
echo $! >/tmp/vg_leak.pid
sleep 3
'
rm -f /var/log/xen/console/guest-xl027n-cli.log
SEQ_CLI=0
xl create -e /root/xl027n-cli.cfg
CLI_DOMID=$(xl domid xl027n-cli)
wait_ready xl027n-cli
for _ in $(seq 1 40); do
    [ "$(xenstore-read "/local/domain/$DRV_DOMID/backend/vif/$CLI_DOMID/0/state" 2>/dev/null || true)" = "4" ] && break
    sleep 0.25
done
run_cli "
python3 - <<'PY'
import ctypes, time, subprocess
lib = ctypes.CDLL('libxenstore.so.4')
lib.xs_open.restype = ctypes.c_void_p
lib.xs_write.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_char_p, ctypes.c_char_p, ctypes.c_uint]
lib.xs_write.restype = ctypes.c_bool
h = lib.xs_open(0)
d = subprocess.check_output(['xenstore-read', 'domid']).decode().strip()
path = f'/local/domain/{d}/device/vif/0/state'.encode()
for _ in range(30):
    for st in (b'5', b'6', b'1', b'4'):
        lib.xs_write(h, 0, path, st, len(st))
        time.sleep(0.01)
lib.xs_close(h)
PY
"
sleep 2
run_drv '
kill -INT $(cat /tmp/vg_leak.pid) 2>/dev/null || true
sleep 3
sync
umount /tmp/out
'
xl destroy xl027n-cli 2>/dev/null || true
xl destroy xl027n-drv 2>/dev/null || true
sleep 1

mount -o loop,ro "$OUT_IMG" /mnt/drv-out
cp -a /mnt/drv-out/* "$OUT/"
umount /mnt/drv-out
losetup -d "$LOOP_OUT" 2>/dev/null || true
losetup -d "$LOOP_RO" 2>/dev/null || true
LOOP_OUT=""
LOOP_RO=""
rm -f "$OUT_IMG"
trap - EXIT

echo "=== SUMMARY OF CAPTURED FILES ($TAG) ==="
ls -lh "$OUT/"
echo "--- drv-info ---"
cat "$OUT/drv-info.txt"
echo "--- normal-check-0218-02 ---"
cat "$OUT/normal-check-0218-02.txt"
echo "--- X44-0218-02 Run 1 devd errors ---"
grep -E 'xenstore read failed|unable to read device state|Removed device|libxl_device.c' "$OUT/devd-0218-02-run1.log" | tail -n 30 || true
echo "--- X44-0218-02 Run 1 valgrind ---"
cat "$OUT/vg-0218-02-run1.log" | head -n 90
echo "--- X44-0218-02 Run 2 & 3 valgrind error summaries ---"
grep -E 'Invalid (read|write)|Address 0x|free'\''d|ERROR SUMMARY' "$OUT/vg-0218-02-run2.log" "$OUT/vg-0218-02-run3.log" | head -n 50 || true
echo "--- stock cycles ---"
cat "$OUT/stock-cycles-summary.txt"
echo "--- X44-0218-01 RSS Runs 1-3 ---"
cat "$OUT/rss-0218-01-run1.txt" "$OUT/rss-0218-01-run2.txt" "$OUT/rss-0218-01-run3.txt"
echo "--- X44-0218-01 Valgrind leak ---"
tail -n 60 "$OUT/vg-0218-01-leak.log" || true
