#!/usr/bin/env bash
set -euo pipefail

OUT="/tmp/xl027n-perf2bm"
rm -rf "$OUT"
mkdir -p "$OUT"

exec 9>/root/e2e/LOCK
flock -w 30 9

cleanup() {
    qvm-kill xl027n-cli 2>/dev/null || true
    qvm-kill xl027n-net 2>/dev/null || true
    sleep 1
    qvm-remove -f xl027n-cli 2>/dev/null || true
    qvm-remove -f xl027n-net 2>/dev/null || true
}
trap cleanup EXIT

echo "=== perf2bm env ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
rpm -q xen-hypervisor xen-libs xen-runtime libvirt-daemon-driver-libxl qubes-core-dom0
xl info | grep -E '^(xen_version|virt_caps|build_id|cc_compiler)'

cleanup
qvm-create --class AppVM --template debian-13-xfce --label green xl027n-net
qvm-prefs xl027n-net provides_network True
qvm-prefs xl027n-net netvm ""
qvm-create --class AppVM --template debian-13-xfce --label yellow xl027n-cli
qvm-prefs xl027n-cli netvm xl027n-net

qvm-start xl027n-net
qvm-start xl027n-cli
sleep 3

NET_DOMID=$(xl domid xl027n-net)
CLI_DOMID=$(xl domid xl027n-cli)
CLI_IP=$(qvm-prefs xl027n-cli ip)
echo "started xl027n-net (domid=$NET_DOMID) and xl027n-cli (domid=$CLI_DOMID ip=$CLI_IP)"

echo "=== Check xendriverdomain.service & xl devd in xl027n-net ==="
qvm-run -u root -p xl027n-net 'bash -s' <<'EOF'
systemctl is-active xendriverdomain.service || true
ps -ef | grep '[x]l devd' || true
dpkg -l xen-utils-common libxenlight* qubes-core-agent-networking 2>&1 | grep '^ii' || true
which valgrind 2>&1 || true
EOF

echo "=== Normal-use check: ping xl027n-net gateway from xl027n-cli ==="
NET_IP=$(qvm-prefs xl027n-net ip)
qvm-run -u root -p xl027n-cli "ip -br a; ping -c 2 -W 2 $NET_IP || true"

echo "=== X44-0218-01 on real Qubes 4.3.2 (unprivileged xl027n-cli cycling device/vif/0/state) ==="
qvm-run -u root -p xl027n-net 'bash -s' <<EOF
PID=\$(pgrep -f 'xl devd' | head -n 1)
BE=/local/domain/${NET_DOMID}/backend/vif/${CLI_DOMID}/0
echo "baseline pid=\$PID online=\$(xenstore-read \$BE/online) state=\$(xenstore-read \$BE/state) \$(grep '^VmRSS:' /proc/\$PID/status) \$(grep '^VmData:' /proc/\$PID/status)"
nohup xenstore-watch "\$BE/state" >/tmp/xs-watch.log 2>&1 </dev/null &
echo \$! >/tmp/watch.pid
EOF

for step in 1 2 3 4; do
    qvm-run -u root -p xl027n-cli 'python3 -' <<'PY'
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
print(f'step done rounds=250 writes=1000 dt={time.monotonic()-t0:.2f}s')
lib.xs_close(h)
PY
    qvm-run -u root -p xl027n-net "bash -s" <<EOF
PID=\$(pgrep -f 'xl devd' | head -n 1)
BE=/local/domain/${NET_DOMID}/backend/vif/${CLI_DOMID}/0
EVS=\$(wc -l </tmp/xs-watch.log 2>/dev/null || echo 0)
echo "after_step_${step} rounds=$((step*250)) watch_events=\$EVS online=\$(xenstore-read \$BE/online) state=\$(xenstore-read \$BE/state) \$(grep '^VmRSS:' /proc/\$PID/status) \$(grep '^VmData:' /proc/\$PID/status)"
EOF
done

sleep 3
qvm-run -u root -p xl027n-net 'bash -s' <<'EOF'
PID=$(pgrep -f 'xl devd' | head -n 1)
EVS=$(wc -l </tmp/xs-watch.log 2>/dev/null || echo 0)
echo "after_idle_3s watch_events=$EVS $(grep '^VmRSS:' /proc/$PID/status) $(grep '^VmData:' /proc/$PID/status)"
kill $(cat /tmp/watch.pid) 2>/dev/null || true
head -n 10 /tmp/xs-watch.log
EOF

echo "=== Before shutdown: nft rules in xl027n-net ==="
qvm-run -u root -p xl027n-net 'bash -s' <<'EOF'
nft list map ip qubes allowed 2>&1 || true
nft list set ip qubes downstream 2>&1 || true
EOF

echo "=== Shutdown xl027n-cli and observe X44-0218-01 RSS retention + X44-0218-02/V-023-01 xldevd.log & nft ==="
qvm-shutdown --wait xl027n-cli || qvm-kill xl027n-cli
sleep 3

qvm-run -u root -p xl027n-net 'bash -s' <<'EOF'
PID=$(pgrep -f 'xl devd' | head -n 1)
echo "after_client_shutdown pid=$PID $(grep '^VmRSS:' /proc/$PID/status) $(grep '^VmData:' /proc/$PID/status)"
echo '--- xldevd.log tail ---'
tail -n 30 /var/log/xen/xldevd.log 2>&1 || journalctl -u xendriverdomain.service -n 30 --no-pager 2>&1 || true
echo '--- nft after client shutdown ---'
nft list map ip qubes allowed 2>&1 || true
nft list set ip qubes downstream 2>&1 || true
EOF

echo "=== dom0 libxl-driver.log tail ==="
tail -n 30 /var/log/libvirt/libxl/libxl-driver.log 2>&1 || true
