#!/usr/bin/env bash
# usage: gui-check.sh: start the GUI daemon for the Windows qube if needed (qvm-start-gui skips it on this host), open Notepad
# with qvm-run and list the qube's window in dom0's window manager (the qube runs in desktop mode)
set -uo pipefail
VM=${WIN_QUBE:-e2e-rv3w-win}
sp=$(pgrep -u user -x xfce4-session | head -1)
XENV=$(tr '\0' '\n' < /proc/"$sp"/environ | grep -E '^(DISPLAY|XAUTHORITY)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
if ! pgrep -f "[q]ubes-guid -N $VM " >/dev/null; then
  su user -s /bin/bash -c "$XENV nohup /usr/bin/qubes-guid -N $VM -c 0xcc0000 -l 1 -q -d $(xl domid "$VM") > /tmp/rv3w-guid.log 2>&1 &"
  sleep 10
fi
pgrep -af "[q]ubes-guid -N $VM " | cut -c1-80
qvm-run -q "$VM" notepad < /dev/null &
GUI_PID=$!
sleep 15
su user -s /bin/bash -c "$XENV timeout 5 wmctrl -l" 2>/dev/null | grep -i "$VM" | cut -c12- | head -3
qvm-run -u SYSTEM -p "$VM" "powershell -NoProfile -Command \"Get-Process notepad -ErrorAction SilentlyContinue | ForEach-Object { 'notepad pid=' + \$_.Id + ' title=' + \$_.MainWindowTitle; Stop-Process -Id \$_.Id -Force }\"" < /dev/null 2>&1 | tr -d '\r' | grep notepad
wait $GUI_PID
