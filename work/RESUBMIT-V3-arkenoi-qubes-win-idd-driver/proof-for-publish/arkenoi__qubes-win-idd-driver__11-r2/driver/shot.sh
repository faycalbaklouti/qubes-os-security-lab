#!/bin/bash
# shot.sh <out.png> : wake dom0 :0 (screensaver off for this shot) and take a full-screen PNG as user
out=$1
sp=$(pgrep -u user -x xfce4-session | head -1)
envs=$(tr '\0' '\n' < /proc/$sp/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
tmp=/tmp/e2e-rv3idd-shot.$$.png
su user -s /bin/bash -c "$envs timeout 5 xfce4-screensaver-command -d >/dev/null 2>&1; timeout 5 xset s reset; timeout 5 xset dpms force on; sleep 1.5; timeout 10 scrot -o $tmp"
mv $tmp "$out"
