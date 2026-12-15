#!/bin/bash
set -u
LOG=/root/completion-20261212/EXP-U29/live/f2-standalone.log
exec > >(tee $LOG) 2>&1
ts() { date -u +%FT%T.%3NZ; }
echo "=== f2 standalone $(ts) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) virtxend=$(pgrep -x virtxend) ==="
FEID=$(xl domid e2e-u29-app 2>/dev/null)
if [ -z "$FEID" ]; then
  qvm-prefs e2e-u29-app netvm e2e-u29-net
  timeout 240 qvm-start e2e-u29-app
  FEID=$(xl domid e2e-u29-app)
fi
NETID=$(xl domid e2e-u29-net)
BPATH="/local/domain/$NETID/backend/vif/$FEID/0"
echo "FEID=$FEID NETID=$NETID BPATH=$BPATH"
xl network-list e2e-u29-app
virsh -c xen:/// domiflist e2e-u29-app | sed '/^$/d'

echo "[1] NetVM stops its own xl devd and holds state=4 in tight python loop for 26s"
timeout 60 qvm-run -q -u root --pass-io e2e-u29-net "systemctl stop xendriverdomain.service; nohup python3 -c 'import subprocess,time; end=time.time()+26
while time.time()<end:
    subprocess.run([\"xenstore-write\",\"$BPATH/state\",\"4\"], stderr=subprocess.DEVNULL)' >/dev/null 2>&1 & echo tight-stalling $BPATH" </dev/null

echo "[2] dom0 runs qvm-prefs e2e-u29-app netvm ''"
s=$(date +%s.%N); qvm-prefs e2e-u29-app netvm '' 2>&1; rc=$?; e=$(date +%s.%N)
echo "detach rc=$rc elapsed=$(echo "$e - $s" | bc)s"
echo "# xl network-list after:"
xl network-list e2e-u29-app
echo "# virsh domiflist after:"
virsh -c xen:/// domiflist e2e-u29-app | sed '/^$/d'
echo "# XenStore FE / libxl / BE after:"
xenstore-ls /local/domain/$FEID/device/vif 2>&1
xenstore-ls /libxl/$FEID/device/vif 2>&1
xenstore-ls /local/domain/$NETID/backend/vif 2>&1
echo "# qvm-ls netvm:"
qvm-ls --raw-data --fields NAME,STATE,NETVM | grep "^e2e-u29-app|"

echo "[3] Wait for staller to finish & restart xl devd in NetVM, then retry qvm-prefs"
sleep 10
timeout 60 qvm-run -q -u root --pass-io e2e-u29-net "systemctl start xendriverdomain.service; pgrep -a xl" </dev/null
qvm-prefs e2e-u29-app netvm '' 2>&1; echo "retry netvm '' rc=$?"
qvm-prefs e2e-u29-app netvm sys-firewall 2>&1; echo "retry netvm sys-firewall rc=$?"
echo "# journalctl virtxend / qubesd last 4:"
journalctl -u virtxend -n 4 --no-pager -o short-precise | cut -c1-200
journalctl -u qubesd -n 4 --no-pager -o short-precise | cut -c1-200

echo "[4] Cleanup: shutdown e2e-u29-app"
timeout 120 qvm-shutdown --wait --force e2e-u29-app; echo "shutdown rc=$?"
echo "virtxend pid=$(pgrep -x virtxend)"
echo "=== end $(ts) ==="
