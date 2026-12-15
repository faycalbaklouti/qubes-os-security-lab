#!/bin/bash
cd /srv/e2e/if3
D=/root/completion-20261212/IF3
LOG="tee -a $D/run-10433-after.log"
./d0 "echo '## '\$(date -u +%FT%TZ)' click at end of the name field, BackSpace x7, type copy' | $LOG; $D/ev.sh mousemove 700 388 click 1; sleep 0.5; $D/ev.sh key --delay 150 BackSpace BackSpace BackSpace BackSpace BackSpace BackSpace BackSpace; $D/ev.sh type --delay 150 copy; sleep 1"
./shot.sh 10433-after-02-name-edited
./d0 "echo '## '\$(date -u +%FT%TZ)' click OK (clone)' | $LOG; $D/ev.sh mousemove 806 486 click 1"
./d0 "for i in \$(seq 1 40); do qvm-check -q e2e-if3.dot-copy 2>/dev/null && break; sleep 2; done; sleep 4; echo \"clone check after ~\$((i*2))s:\" | $LOG; qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,LABEL e2e-if3.dot e2e-if3.dot-copy 2>&1 | $LOG"
./shot.sh 10433-after-03-cloned
./d0 "{ for w in \$($D/u.sh xdotool search --onlyvisible --name . 2>/dev/null); do n=\$($D/u.sh xdotool getwindowname \$w 2>/dev/null); case \"\$n\" in *rror*|Qube\ Manager|*lone*|*uccess*|*ettings*) echo \"\$w \$n \$($D/u.sh xdotool getwindowgeometry \$w | tr '\n' ' ')\";; esac; done; } | $LOG"
