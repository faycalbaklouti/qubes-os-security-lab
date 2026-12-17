#!/bin/bash
set -euo pipefail
LOG="/root/e2e/exp-u73/matrix-logs/M10_and_notest_v3.log"
exec > >(tee "$LOG") 2>&1

qvm-run -u root --pass-io e2e-exp-u73-gw 'tar -chf - -C / usr/sbin/tor usr/bin/tor-gencert $(ldd /usr/sbin/tor | awk "/libevent/ {sub(\"^/\",\"\",\$3); print \$3}")' </dev/null \
  | qvm-run -u root --pass-io e2e-exp-u73-net 'cat > /rw/tor-bins.tar && tar xf /rw/tor-bins.tar -C / && ldconfig'

start_tornet_from_snap() {
  local T_NOW
  T_NOW=$(date -u +%s.%N)
  qvm-run -u root --pass-io e2e-exp-u73-net "bash -s" <<INNER
set -e
[ -x /usr/sbin/tor ] || { tar xf /rw/tor-bins.tar -C / && ldconfig; }
ip link add dummy0 type dummy 2>/dev/null || true
ip link set dummy0 up
ip addr show dev dummy0 | grep -q 198.51.100.10 || ip addr add 198.51.100.10/24 dev dummy0
nft list chain ip qubes input | grep -q 198.51.100.10 || nft insert rule ip qubes input iifname "vif*" ip daddr 198.51.100.10 tcp dport { 5001-5003, 5011-5013, 7001-7003, 7011-7013 } accept
systemctl stop exp-u73-tornet-snap 2>/dev/null || true
systemctl reset-failed exp-u73-tornet-snap 2>/dev/null || true
pkill -f '/run/exp-u73-tornet' 2>/dev/null || true
rm -rf /run/exp-u73-tornet
cp -a /rw/exp-u73-tornet-snap /run/exp-u73-tornet
date -u -s "@${T_NOW}" >/dev/null
systemd-run --unit=exp-u73-tornet-snap /usr/bin/python3 -u /usr/local/bin/run_snap_tornet.py
sleep 8
ss -tlnp | grep 198.51.100.10 | head -n 15
INNER
}

echo "=== 1. Restart tornet from saved snapshot (with tor binary restored) ==="
start_tornet_from_snap

echo "=== 2. Run bwd_7200s WITH TestingTorNetwork=0 on e2e-exp-u73-gw ==="
python3 -u - <<'PY'
import sys, time
sys.path.insert(0, "/root/e2e/exp-u73")
from pathlib import Path
import probe_m5_dormant as pm
boot_id = Path("/proc/sys/kernel/random/boot_id").read_text().strip()
pm.test_bwd_offset("bwd_7200s_notest", -7200, time.time(), time.monotonic(), boot_id, pm.get_onion0())
PY

echo "=== 3. Verify TestingTorNetwork=0 on live e2e-exp-u73-gw ==="
qvm-run -u root --pass-io e2e-exp-u73-gw 'su -s /bin/bash debian-tor -c "python3 -c \"from stem.connection import connect; c=connect(); print(\\\"TestingTorNetwork=\\\", c.get_conf(\\\"TestingTorNetwork\\\"), \\\"DormantTimeoutEnabled=\\\", c.get_conf(\\\"DormantTimeoutEnabled\\\"), \\\"DormantClientTimeout=\\\", c.get_conf(\\\"DormantClientTimeout\\\")); c.close()\""' </dev/null

echo "=== 4. Clean M10_sysnet_restart (GW & WS synced, qvm-kill + qvm-start e2e-exp-u73-net) ==="
ONION0=$(awk -F'"' '/SDWDATE_POOL_ZERO/{getline; split($2,a," "); print a[1]}' /root/e2e/exp-u73/sdwdate_50_user.conf)
GW_BOOT_BEFORE=$(qvm-run -u root --pass-io e2e-exp-u73-gw 'cat /proc/sys/kernel/random/boot_id' </dev/null)
WS_BOOT_BEFORE=$(qvm-run -u root --pass-io e2e-exp-u73-ws 'cat /proc/sys/kernel/random/boot_id' </dev/null)
GW_UTC_BEFORE=$(qvm-run -u root --pass-io e2e-exp-u73-gw 'date -u +%s.%N' </dev/null)
WS_UTC_BEFORE=$(qvm-run -u root --pass-io e2e-exp-u73-ws 'date -u +%s.%N' </dev/null)
DOM0_BEFORE=$(date -u +%s.%N)
echo "BEFORE: dom0=$DOM0_BEFORE gw_boot=$GW_BOOT_BEFORE gw_utc=$GW_UTC_BEFORE ws_boot=$WS_BOOT_BEFORE ws_utc=$WS_UTC_BEFORE"

qvm-kill e2e-exp-u73-net
sleep 2
qvm-start e2e-exp-u73-net
start_tornet_from_snap
sleep 15

GW_BOOT_AFTER=$(qvm-run -u root --pass-io e2e-exp-u73-gw 'cat /proc/sys/kernel/random/boot_id' </dev/null)
WS_BOOT_AFTER=$(qvm-run -u root --pass-io e2e-exp-u73-ws 'cat /proc/sys/kernel/random/boot_id' </dev/null)
GW_UTC_AFTER=$(qvm-run -u root --pass-io e2e-exp-u73-gw 'date -u +%s.%N' </dev/null)
WS_UTC_AFTER=$(qvm-run -u root --pass-io e2e-exp-u73-ws 'date -u +%s.%N' </dev/null)
DOM0_AFTER=$(date -u +%s.%N)
echo "AFTER: dom0=$DOM0_AFTER gw_boot=$GW_BOOT_AFTER gw_utc=$GW_UTC_AFTER ws_boot=$WS_BOOT_AFTER ws_utc=$WS_UTC_AFTER"
qvm-run -u root --pass-io e2e-exp-u73-gw 'echo "GW_CIRC=$(/usr/bin/tor-circuit-established-check 2>&1 || true) GW_DORMANT=$(/usr/bin/tor-dormant-check 2>&1 || true)"; cat /run/sdwdate/status; echo' </dev/null
qvm-run -u root --pass-io e2e-exp-u73-ws "cat /run/sdwdate/status; echo; su - user -c 'curl -sS -D - --max-time 25 --socks5-hostname 127.0.0.1:9150 ${ONION0}/after-net-kill' 2>&1; echo CURL_RC=\$?" </dev/null
