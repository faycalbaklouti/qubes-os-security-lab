#!/bin/bash
set -euo pipefail
LOG="/root/e2e/exp-u73/matrix-logs/M10_and_extra.log"
exec > >(tee "$LOG") 2>&1

echo "=== 1. VERIFY whonix_firewall env-var vs --mode CLI on live GW & WS ==="
qvm-run -u root --pass-io e2e-exp-u73-gw '
rm -f /run/sdwdate/first_success /run/sdwdate/success
echo "--- GW: firewall_mode=timesync-fail-closed whonix_firewall --dry-run ---"
firewall_mode="timesync-fail-closed" whonix_firewall --dry-run | grep -E "Running in|not opening|full mode|timesync" || true
echo "--- GW: whonix_firewall --dry-run --mode timesync-fail-closed ---"
whonix_firewall --dry-run --mode timesync-fail-closed | grep -E "Running in|not opening|full mode|timesync" || true
' </dev/null

qvm-run -u root --pass-io e2e-exp-u73-ws '
rm -f /run/sdwdate/first_success /run/sdwdate/success
echo "--- WS: firewall_mode=timesync-fail-closed whonix_firewall --dry-run ---"
firewall_mode="timesync-fail-closed" whonix_firewall --dry-run | grep -E "Running in|not opening|full mode|timesync" || true
echo "--- WS: whonix_firewall --dry-run --mode timesync-fail-closed ---"
whonix_firewall --dry-run --mode timesync-fail-closed | grep -E "Running in|not opening|full mode|timesync" || true
' </dev/null

echo "=== 2. VERIFY bwd_7200s WITH TestingTorNetwork REMOVED FROM GW TORRC ==="
# Run quick check removing TestingTorNetwork 1 from e2e-exp-u73-gw (using only DirAuthority + ClientRejectInternalAddresses 0 + EnforceDistinctSubnets 0 + TestingDirAuth...)
qvm-run -u root --pass-io e2e-exp-u73-gw '
grep -v "^TestingTorNetwork" /etc/torrc.d/99_exp_u73_local.conf > /tmp/99_notest.conf
cat /tmp/99_notest.conf
' </dev/null

echo "=== 3. RUN M10_sysnet_restart (with --force) ==="
sed -i 's/\["qvm-shutdown", "--wait", NETVM\]/["qvm-shutdown", "--force", "--wait", NETVM]/' /root/e2e/exp-u73/run_m10_m11.py
python3 -u /root/e2e/exp-u73/run_m10_m11.py M10_sysnet_restart

echo "=== 4. VERIFY M10_sysnet_restart.json ==="
cat /root/e2e/exp-u73/matrix-logs/M10_sysnet_restart.json
