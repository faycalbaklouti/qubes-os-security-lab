#!/bin/bash
set -euo pipefail
LOG="/root/e2e/exp-u73/matrix-logs/notest_12h_and_m10.log"
exec > >(tee "$LOG") 2>&1

echo "=== 1. Test bwd_43200s (-12h) WITH TestingTorNetwork=0 on e2e-exp-u73-gw ==="
python3 -u - <<'PY'
import sys, time
sys.path.insert(0, "/root/e2e/exp-u73")
from pathlib import Path
import probe_m5_dormant as pm
boot_id = Path("/proc/sys/kernel/random/boot_id").read_text().strip()
pm.test_bwd_offset("bwd_43200s_notest", -43200, time.time(), time.monotonic(), boot_id, pm.get_onion0())
PY

echo "=== 2. Check why M10 rebooted GW earlier & run netvm detach/restart/reattach M10 ==="
ONION0=$(awk -F'"' '/SDWDATE_POOL_ZERO/{getline; split($2,a," "); print a[1]}' /root/e2e/exp-u73/sdwdate_50_user.conf)
qvm-run -u root --pass-io e2e-exp-u73-gw 'date -u; cat /run/sdwdate/status; echo; /usr/bin/tor-circuit-established-check || true; /usr/bin/tor-dormant-check || true' </dev/null
qvm-run -u root --pass-io e2e-exp-u73-ws 'date -u; cat /run/sdwdate/status; echo' </dev/null

GW_BOOT_B=$(qvm-run -u root --pass-io e2e-exp-u73-gw 'cat /proc/sys/kernel/random/boot_id' </dev/null)
WS_BOOT_B=$(qvm-run -u root --pass-io e2e-exp-u73-ws 'cat /proc/sys/kernel/random/boot_id' </dev/null)
GW_UTC_B=$(qvm-run -u root --pass-io e2e-exp-u73-gw 'date -u +%s.%N' </dev/null)
WS_UTC_B=$(qvm-run -u root --pass-io e2e-exp-u73-ws 'date -u +%s.%N' </dev/null)
echo "M10_CLEAN_BEFORE: dom0=$(date -u +%s.%N) gw_boot=$GW_BOOT_B gw_utc=$GW_UTC_B ws_boot=$WS_BOOT_B ws_utc=$WS_UTC_B"

qvm-prefs e2e-exp-u73-gw netvm ""
qvm-shutdown --wait --timeout 25 e2e-exp-u73-net || qvm-kill e2e-exp-u73-net
sleep 2
qvm-start e2e-exp-u73-net
T_NOW=$(date -u +%s.%N)
qvm-run -u root --pass-io e2e-exp-u73-net "bash -s" <<INNER
set -e
tar xf /rw/tor-bins.tar -C / && ldconfig
ip link add dummy0 type dummy 2>/dev/null || true
ip link set dummy0 up
ip addr add 198.51.100.10/24 dev dummy0
nft insert rule ip qubes input iifname "vif*" ip daddr 198.51.100.10 tcp dport { 5001-5003, 5011-5013, 7001-7003, 7011-7013 } accept
rm -rf /run/exp-u73-tornet && cp -a /rw/exp-u73-tornet-snap /run/exp-u73-tornet
date -u -s "@${T_NOW}" >/dev/null
systemd-run --unit=exp-u73-tornet-snap /usr/bin/python3 -u /usr/local/bin/run_snap_tornet.py
sleep 8
INNER
qvm-prefs e2e-exp-u73-gw netvm e2e-exp-u73-net
sleep 15

GW_BOOT_A=$(qvm-run -u root --pass-io e2e-exp-u73-gw 'cat /proc/sys/kernel/random/boot_id' </dev/null)
WS_BOOT_A=$(qvm-run -u root --pass-io e2e-exp-u73-ws 'cat /proc/sys/kernel/random/boot_id' </dev/null)
GW_UTC_A=$(qvm-run -u root --pass-io e2e-exp-u73-gw 'date -u +%s.%N' </dev/null)
WS_UTC_A=$(qvm-run -u root --pass-io e2e-exp-u73-ws 'date -u +%s.%N' </dev/null)
echo "M10_CLEAN_AFTER: dom0=$(date -u +%s.%N) gw_boot=$GW_BOOT_A gw_utc=$GW_UTC_A ws_boot=$WS_BOOT_A ws_utc=$WS_UTC_A"
qvm-run -u root --pass-io e2e-exp-u73-gw 'echo "GW_CIRC=$(/usr/bin/tor-circuit-established-check 2>&1 || true) GW_DORMANT=$(/usr/bin/tor-dormant-check 2>&1 || true)"; cat /run/sdwdate/status; echo' </dev/null
qvm-run -u root --pass-io e2e-exp-u73-ws "cat /run/sdwdate/status; echo; su - user -c 'curl -sS -D - --max-time 25 --socks5-hostname 127.0.0.1:9150 ${ONION0}/m10-ok' 2>&1; echo CURL_RC=\$?" </dev/null
