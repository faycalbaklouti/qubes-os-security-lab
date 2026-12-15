#!/bin/bash
# Runs in dom0 as root. "display.sh on": unlock and wake :0 and keep it on for the run; "display.sh off": restore.
set -u
D=/root/e2e/run
B=$(cat /proc/sys/kernel/random/boot_id)
senv() { tr '\0' '\n' < /proc/$(pgrep -u user -x xfce4-panel | head -1)/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|SESSION_MANAGER|HOME|PATH|USER|LOGNAME|LANG)=' | tr '\n' ' '; }
asuser() { (cd / && env -i $(senv) runuser -u user -- "$@" < /dev/null); }
swap() { echo "$(date -u +%FT%TZ) sdw-run NOTE $* (boot_id $B)" >> /root/e2e/SWAP.log; }
if [ "$1" = on ]; then
  echo "screensaver at the start: $(asuser timeout 5 xfce4-screensaver-command -q | head -1)"
  asuser xset q | awk '/timeout:/{print $2, $4}' > $D/xs_old
  asuser xset q | awk '/Standby:/{print $2, $4, $6}' > $D/dpms_old
  SID=$(loginctl list-sessions --no-legend | awk '$3 == "user" && $4 == "seat0" {print $1}' | head -1)
  loginctl unlock-session "$SID"
  asuser timeout 5 xfce4-screensaver-command -d > /dev/null
  (cd / && env -i $(senv) runuser -u user -- setsid -f xfce4-screensaver-command -i -n sdw-run -r screenshots > /dev/null 2>&1 < /dev/null)
  asuser xset dpms force on
  asuser xset s reset
  asuser xset s off
  asuser xset -dpms
  swap "xfce4-screensaver inhibited, X screensaver and DPMS off for the run (were: s $(cat $D/xs_old), dpms $(cat $D/dpms_old)), restored at the end"
  sleep 2
  echo "screensaver now: $(asuser timeout 5 xfce4-screensaver-command -q | head -1), session $SID"
else
  pkill -u user -f "xfce4-screensaver-command -i -n sdw-run"
  asuser xset s $(cat $D/xs_old)
  asuser xset +dpms
  asuser xset dpms $(cat $D/dpms_old)
  swap "screensaver inhibit released, X screensaver (s $(cat $D/xs_old)) and DPMS (dpms $(cat $D/dpms_old), enabled) restored"
  asuser xset q | grep -E "timeout:|Standby:|DPMS is"
fi
