#!/bin/bash
# ssaver.sh off|on : disable / restore the X screensaver and DPMS timers for the test window
sp=$(pgrep -u user -x xfce4-session | head -1)
envs=$(tr '\0' '\n' < /proc/$sp/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
if [ "$1" = off ]; then
  su user -s /bin/bash -c "$envs timeout 5 xset s off; timeout 5 xset -dpms; timeout 5 xset dpms force on 2>/dev/null; timeout 5 xfce4-screensaver-command -d; timeout 5 xset q | grep -E 'timeout|DPMS is|Monitor'"
else
  su user -s /bin/bash -c "$envs timeout 5 xset s 300 300; timeout 5 xset +dpms; timeout 5 xset dpms 600 0 900; timeout 5 xset q | grep -E 'timeout|DPMS is|Standby'"
fi
