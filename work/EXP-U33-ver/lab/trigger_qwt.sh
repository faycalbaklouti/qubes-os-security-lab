#!/usr/bin/env bash
set -euo pipefail
VM="${1:-e2e-u33v-win}"
OUT="${2:-/root/e2e/EXP-U33-ver/win-trig.png}"
sp=$(pgrep -u user -x xfce4-session | head -1)
eval "$(tr '\0' '\n' < /proc/"$sp"/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | sed 's/^/export /')"
flock -w 30 /root/e2e/LOCK.display bash -c "
  su user -s /bin/bash -c 'DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY DBUS_SESSION_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS timeout 5 xfce4-screensaver-command -d 2>/dev/null || true'
  wid=\$(su user -s /bin/bash -c \"DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xdotool search --name '$VM'\" | tail -1)
  echo WID=\$wid
  su user -s /bin/bash -c \"DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xdotool windowactivate --sync \$wid\"
  su user -s /bin/bash -c \"DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xdotool mousemove 100 350 click 1\"
  sleep 1
  su user -s /bin/bash -c \"DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xdotool key Super_L+r\"
  sleep 1
  su user -s /bin/bash -c \"DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 10 xdotool type --delay 30 'cmd /c if exist D:\run.bat (D:\run.bat) else if exist E:\run.bat (E:\run.bat)'\"
  su user -s /bin/bash -c \"DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xdotool key Return\"
  sleep 4
  su user -s /bin/bash -c 'DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 10 xfce4-screenshooter -f -s /tmp/u33v-trig.png'
  mv -f /tmp/u33v-trig.png '$OUT'
"
ls -lh "$OUT"
