#!/usr/bin/env bash
set -euo pipefail
VM="${1:-e2e-u33v-win}"
OUT="${2:-/root/e2e/EXP-U33-ver/win-screen.png}"
sp=$(pgrep -u user -x xfce4-session | head -1)
eval "$(tr '\0' '\n' < /proc/"$sp"/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | sed 's/^/export /')"
DOMID=$(xl domid "$VM")
STUBID=$(xl domid "${VM}-dm" 2>/dev/null || true)
if ! pgrep -f "qubes-guid.*${VM}" >/dev/null 2>&1; then
  su user -s /bin/bash -c "DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 15 qvm-start-gui --force --force-stubdomain '$VM'" || true
  sleep 2
fi
if ! pgrep -f "qubes-guid.*${VM}" >/dev/null 2>&1; then
  if [ -n "$STUBID" ]; then
    su user -s /bin/bash -c "DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY nohup /usr/bin/qubes-guid -d $STUBID -t $DOMID -N '$VM' -c 0xcc0000 -l 1 -q >/tmp/guid-${VM}.log 2>&1 &"
    sleep 3
  fi
fi
pgrep -af "qubes-guid.*${VM}" || cat "/tmp/guid-${VM}.log" 2>/dev/null || true
flock -w 30 /root/e2e/LOCK.display bash -c "
  su user -s /bin/bash -c 'DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY DBUS_SESSION_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS timeout 5 xfce4-screensaver-command -d 2>/dev/null || true'
  su user -s /bin/bash -c 'DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xset s reset dpms force on 2>/dev/null || true'
  wid=\$(su user -s /bin/bash -c \"DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xdotool search --name '$VM'\" | tail -1 || true)
  if [ -n \"\$wid\" ]; then
    su user -s /bin/bash -c \"DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xdotool windowactivate --sync \$wid 2>/dev/null || true\"
  fi
  sleep 1
  su user -s /bin/bash -c 'DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 10 xfce4-screenshooter -f -s /tmp/u33v-snap.png'
  mv -f /tmp/u33v-snap.png '$OUT'
"
ls -lh "$OUT"
