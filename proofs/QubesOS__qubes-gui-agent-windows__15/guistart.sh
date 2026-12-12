#!/bin/bash
# guistart.sh <vm>: (re)start the dom0 GUI daemon for a running qube from the user's session;
# removes a stale guid pidfile left by a qubes-guid that exited (gui-agent restarts in Windows)
vm=$1
xid=$(xl domid "$vm" 2>/dev/null)
pf=/var/run/qubes/guid-running.$xid
if [ -n "$xid" ] && [ -f "$pf" ] && ! kill -0 "$(cat $pf)" 2>/dev/null; then rm -f "$pf"; echo "removed stale $pf"; fi
sp=$(pgrep -u user -x xfce4-session | head -1)
envs=$(tr '\0' '\n' < /proc/$sp/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
su user -s /bin/bash -c "$envs timeout 60 qvm-start-daemon $vm" 2>&1 | tail -2
sleep 5
pgrep -af "qubes-guid -N $vm " | cut -c1-60
