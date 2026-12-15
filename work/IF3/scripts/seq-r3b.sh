#!/bin/bash
cd /srv/e2e/if3
D=/root/completion-20261212/IF3
LOG="tee -a $D/regress-10996.log"
./d0 "echo '## click Rename '\$(date -u +%FT%TZ) | $LOG; $D/ev.sh mousemove 835 154 click 1"; sleep 3
./shot.sh 10996-regress-06-rename-dialog
./d0 "echo '## replace the name: ctrl+a, type e2e-if3-c, Return' | $LOG; $D/ev.sh key ctrl+a; $D/ev.sh type --delay 120 e2e-if3-c; sleep 1"
./shot.sh 10996-regress-07-rename-typed
./d0 "$D/ev.sh key Return"; sleep 10
./shot.sh 10996-regress-08-renamed-settings-closed
./d0 "{ qvm-ls --raw-data --fields NAME,STATE e2e-if3-b e2e-if3-c 2>&1; for w in \$($D/u.sh xdotool search --onlyvisible --name . 2>/dev/null); do n=\$($D/u.sh xdotool getwindowname \$w 2>/dev/null); case \"\$n\" in *rror*|Qube\ Manager|*ettings*|*ename*) echo \"\$w \$n\";; esac; done; pgrep -f /usr/bin/qubes-qube-manager >/dev/null && echo 'qubes-qube-manager still running' || echo '(qubes-qube-manager not running)'; echo '## terminal log:'; cat /tmp/if3-qm-run3.log; } | $LOG"
