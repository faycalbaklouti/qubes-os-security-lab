#!/bin/bash
# pr21-edit.sh <dir>: (caller holds LOCK.display) edit notes.txt in the Windows editor window like a user: type, Ctrl+S, close
D=$1
sp=$(pgrep -u user -x xfce4-session | head -1)
envs=$(tr '\0' '\n' < /proc/$sp/environ | grep -E '^(DISPLAY|XAUTHORITY)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
X() { su user -s /bin/bash -c "$envs $*"; }
wid=$(X "timeout 5 xdotool search --onlyvisible --name 'notes.txt'" | tail -1)
echo "editor window: $wid $(X "timeout 5 xdotool getwindowname $wid")" | tee -a $D/events.log
X "timeout 5 xdotool windowactivate --sync $wid"; sleep 1
echo "$(date +%s.%N) key ctrl+End" >> $D/events.log; X "timeout 5 xdotool key --window $wid ctrl+End"
echo "$(date +%s.%N) type 'edited in Windows'" >> $D/events.log; X "timeout 10 xdotool type --delay 80 'edited in Windows'"
echo "$(date +%s.%N) key ctrl+s" >> $D/events.log; X "timeout 5 xdotool key ctrl+s"; sleep 2
bash /root/e2e/L7/fullshot.sh $D/screen-edited.png 'notes.txt'
echo "$(date +%s.%N) key alt+F4" >> $D/events.log; X "timeout 5 xdotool key alt+F4"; sleep 3
