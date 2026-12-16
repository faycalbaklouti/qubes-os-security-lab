#!/bin/bash
# run-arm.sh <arm> <variant>: install <variant> of gui-agent.exe (stock, master or pr16), restart the qube, run the #16 scenario with
# the test GUI daemon (F12 sent as keycode 0x41414141), collect the agent log and Notepad's text. Log: runs/<arm>/run.log
set -uo pipefail
D=<run dir>; VM=win11-test; ARM=$1; V=$2; K=${3:-0x41414141}
export WIN_QUBE=$VM
mkdir -p $D/runs/$ARM; exec > >(tee $D/runs/$ARM/run.log) 2>&1
echo "=== pr16 arm $ARM (gui-agent $V, test keycode $K) $(date -u +%FT%TZ) KSM run=$(cat /sys/kernel/mm/ksm/run)"
sp=$(pgrep -u user -x xfce4-session | head -1)
XENV=$(tr '\0' '\n' < /proc/$sp/environ | grep -E '^(DISPLAY|XAUTHORITY)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
[ "$V" = stock ] || bash $D/wpush.sh $D/build/$V/gui-agent.exe "C:\\rv3gaw2\\$V\\gui-agent.exe"
bash $D/wrun.sh SYSTEM $D/swap-gui.ps1 -v $V | grep -E "installed|SWAP_DONE"
echo "--- restart the qube"
for p in $(pgrep -f "qubes-guid-test -N $VM "); do kill $p; done
qvm-shutdown --wait --timeout 240 $VM || { echo "shutdown timed out, killing"; qvm-kill $VM; }
qvm-start $VM; echo "start rc=$?"
xid=$(xl domid $VM); rm -f /var/run/qubes/guid-running.$xid
for p in $(pgrep -f "[q]ubes-guid -N $VM "); do kill $p; done
su user -s /bin/bash -c "$XENV E2E_L7_BADKEY=$K nohup /tmp/qubes-guid-test -N $VM -c 0xcc0000 -l 1 -q -d $xid > /tmp/rv3gaw2-guid.log 2>&1 &"
for i in $(seq 1 36); do timeout 20 qvm-run -u SYSTEM -p $VM "cmd /c echo qrexec-ok" < /dev/null 2>/dev/null | grep -q qrexec-ok && { echo "qrexec answers at $(date -u +%T)"; break; }; sleep 10; done
sleep 30
echo "--- test GUI daemon: $(pgrep -af "qubes-guid-test -N $VM " | cut -c1-70) sha256 $(sha256sum /tmp/qubes-guid-test | cut -c1-16)"
qvm-run -u SYSTEM -p $VM "powershell -NoProfile -Command \"'running gui-agent.exe sha256 ' + (Get-FileHash 'C:\\Program Files\\Qubes Tools\\bin\\gui-agent.exe').Hash.ToLower()\"" < /dev/null 2>&1 | tr -d '\r' | grep sha256
qvm-run -q $VM notepad < /dev/null &
sleep 20
flock -w 900 <display lock> bash $D/keys.sh $D/runs/$ARM $VM
sleep 5
echo "--- Notepad window in the qube"
qvm-run -u SYSTEM -p $VM "powershell -NoProfile -Command \"Get-Process notepad -ErrorAction SilentlyContinue | ForEach-Object { 'notepad pid=' + \$_.Id + ' title=' + \$_.MainWindowTitle }\"" < /dev/null 2>&1 | tr -d '\r' | grep notepad
echo "--- gui-agent log (last 6 minutes)"
bash $D/wrun.sh SYSTEM $D/agentlog.ps1 -min 6
echo "--- test GUI daemon still running: $(pgrep -f "qubes-guid-test -N $VM " >/dev/null && echo yes || echo no)"
qvm-run -u SYSTEM -p $VM "powershell -NoProfile -Command \"Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force\"" < /dev/null >/dev/null 2>&1
for p in $(pgrep -f "qubes-guid-test -N $VM "); do kill $p; done
echo "=== done $ARM $(date -u +%FT%TZ)"
