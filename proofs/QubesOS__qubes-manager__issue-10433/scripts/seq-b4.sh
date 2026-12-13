#!/bin/bash
cd /srv/e2e/if3
D=/root/completion-20261212/IF3
RLOG="tee -a $D/regress-10433.log"
./d0 "echo '## '\$(date -u +%FT%TZ)' Clone qube for e2e-if3-a; type e2e-if3-new over the preselected name' | $RLOG; $D/ev.sh mousemove 148 678 click 1; sleep 3; $D/ev.sh type --delay 120 e2e-if3-new; sleep 1"
./shot.sh 10433-regress-02-typed-over-selection
./d0 "echo '## '\$(date -u +%FT%TZ)' type \" x/y+z\" at the end (space, slash and plus must be refused)' | $RLOG; $D/ev.sh type --delay 150 ' x/y+z'; sleep 1"
./shot.sh 10433-regress-03-invalid-chars-refused
./d0 "echo '## '\$(date -u +%FT%TZ)' Cancel' | $RLOG; $D/ev.sh mousemove 892 486 click 1; sleep 2; { echo 'qubes named e2e-if3*:'; qvm-ls --raw-list | grep e2e-if3; for w in \$($D/u.sh xdotool search --onlyvisible --name . 2>/dev/null); do n=\$($D/u.sh xdotool getwindowname \$w 2>/dev/null); case \"\$n\" in *rror*|Qube\ Manager|*lone*) echo \"\$w \$n\";; esac; done; } | $RLOG"
./shot.sh 10433-regress-04-cancelled
