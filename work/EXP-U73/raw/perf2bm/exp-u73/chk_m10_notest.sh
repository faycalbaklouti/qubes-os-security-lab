#!/bin/bash
set -euo pipefail
echo "=== Check M10 GW & WS uptime/network/tor ==="
qvm-run -u root --pass-io e2e-exp-u73-gw '
echo "gw_boot_id=$(cat /proc/sys/kernel/random/boot_id) uptime=$(cat /proc/uptime) date=$(date -u +%s.%N)"
ip -br a; ip route
systemctl is-active tor@default sdwdate qubes-network-uplink@eth0 2>&1 || true
journalctl -u tor@default -u qubes-network-uplink@eth0 --no-pager -n 15
' </dev/null
qvm-run -u root --pass-io e2e-exp-u73-ws '
echo "ws_boot_id=$(cat /proc/sys/kernel/random/boot_id) uptime=$(cat /proc/uptime) date=$(date -u +%s.%N)"
systemctl is-active sdwdate 2>&1 || true
' </dev/null

echo "=== Test bwd_7200s WITH TestingTorNetwork=0 on e2e-exp-u73-gw ==="
qvm-shutdown --wait --timeout 20 e2e-exp-u73-ws e2e-exp-u73-gw || true
qvm-kill e2e-exp-u73-ws 2>/dev/null || true
qvm-kill e2e-exp-u73-gw 2>/dev/null || true
sleep 2

qvm-start e2e-exp-u73-gw-tpl
qvm-run -u root --pass-io e2e-exp-u73-gw-tpl 'sed -i "/^TestingTorNetwork/d" /etc/torrc.d/99_exp_u73_local.conf && cat /etc/torrc.d/99_exp_u73_local.conf' </dev/null
qvm-shutdown --wait e2e-exp-u73-gw-tpl

python3 -u - <<'PY' | tee /root/e2e/exp-u73/matrix-logs/probe_bwd_7200s_notest.log
import sys
sys.path.insert(0, "/root/e2e/exp-u73")
import time
from pathlib import Path
import probe_m5_dormant as pm
pm.LOG_DIR.mkdir(parents=True, exist_ok=True)
boot_id = Path("/proc/sys/kernel/random/boot_id").read_text().strip()
pm.test_bwd_offset("bwd_7200s_notest", -7200, time.time(), time.monotonic(), boot_id, pm.get_onion0())
PY
