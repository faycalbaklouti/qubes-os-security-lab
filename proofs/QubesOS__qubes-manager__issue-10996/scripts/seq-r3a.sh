#!/bin/bash
cd /srv/e2e/if3
D=/root/completion-20261212/IF3
LOG="tee -a $D/regress-10996.log"
./d0 "echo '## R3: Qube Settings rename (settings.py clear_threads path) '\$(date -u +%FT%TZ) | $LOG; $D/ev.sh mousemove 80 364 click 1"; sleep 1
./d0 "$D/ev.sh mousemove 546 105 click 1"; sleep 8
./d0 "S=\$($D/u.sh xdotool search --name 'Settings: e2e-if3-b' | head -1); echo settings window \$S | $LOG; $D/u.sh xdotool getwindowgeometry \$S | $LOG"
./shot.sh 10996-regress-05-settings-open
