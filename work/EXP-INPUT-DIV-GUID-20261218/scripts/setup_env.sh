#!/bin/bash
set -euo pipefail

BASE=/root/e2e/EXP-INPUT-DIV-GUID-20261218
mkdir -p "$BASE/logs" "$BASE/scripts"

install -m 0755 "$BASE/scripts/start_guid.py" /tmp/e2e-guid-start_guid.py
install -m 0755 "$BASE/scripts/x11_target_win.py" /tmp/e2e-guid-x11_target_win.py

echo "=== START STOCK qubes-guid FOR e2e-guid-vic ==="
if ! pgrep -f "qubes-guid -N e2e-guid-vic" >/dev/null 2>&1; then
  su - user -c "DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority python3 /tmp/e2e-guid-start_guid.py e2e-guid-vic"
fi
sleep 1

echo "=== START vchan_daemon.py IN e2e-guid-obs ==="
pkill -f "qubes-guid -N e2e-guid-obs" 2>/dev/null || true
sleep 0.5
qvm-run -p -u root e2e-guid-obs '
systemctl stop qubes-gui-agent.service 2>/dev/null || true
pkill -f "/usr/bin/qubes-gui" 2>/dev/null || true
pkill -f "/tmp/vchan_daemon.py" 2>/dev/null || true
rm -f /tmp/vchan_state.json /tmp/vchan_events.jsonl /tmp/vchan_cmd.sock
sleep 0.5
nohup python3 /tmp/vchan_daemon.py >/tmp/vchan_daemon.log 2>&1 </dev/null &
for i in $(seq 1 30); do
  if [ -f /tmp/vchan_state.json ]; then
    cat /tmp/vchan_state.json; echo
    break
  fi
  sleep 0.2
done
'

echo "=== START STOCK qubes-guid FOR e2e-guid-obs ==="
su - user -c "DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority python3 /tmp/e2e-guid-start_guid.py e2e-guid-obs"
sleep 1

echo "=== VERIFY BOTH qubes-guid & VCHAN CONNECTION ==="
ps -ef | grep -E "qubes-guid.*e2e-guid-" | grep -v grep || true
qvm-run -p -u root e2e-guid-obs 'cat /tmp/vchan_state.json; echo; python3 /tmp/vchan_ctl.py "{\"op\":\"ping\"}"'

echo "=== SCREENSAVER STATUS ==="
su - user -c "DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus xfce4-screensaver-command --query" 2>&1 || true
