#!/bin/bash
cd /srv/e2e/if3
D=/root/completion-20261212/IF3
LOG="tee -a $D/regress-10996.log"
./d0 "echo '## R2: normal start of e2e-if3.dot, then Shutdown ('\$(date -u +%FT%TZ)')' | $LOG; $D/ev.sh mousemove 80 394 click 1"; sleep 1
./d0 "$D/ev.sh mousemove 222 105 click 1"
./d0 "for i in \$(seq 1 60); do qvm-check -q --running e2e-if3.dot && break; sleep 3; done; echo \"running after ~\$((i*3))s: \$(qvm-ls --raw-data --fields NAME,STATE e2e-if3.dot)\" | $LOG"
sleep 3
./shot.sh 10996-regress-03-normal-start-running
./d0 "echo '## click Shutdown ('\$(date -u +%FT%TZ)')' | $LOG; $D/ev.sh mousemove 418 105 click 1"
./d0 "for i in \$(seq 1 60); do qvm-check -q --running e2e-if3.dot || break; sleep 3; done; sleep 2; echo \"after shutdown: \$(qvm-ls --raw-data --fields NAME,STATE e2e-if3.dot)\" | $LOG"
sleep 3
./shot.sh 10996-regress-04-normal-shutdown-halted
./d0 "{ for w in \$($D/u.sh xdotool search --onlyvisible --name . 2>/dev/null); do n=\$($D/u.sh xdotool getwindowname \$w 2>/dev/null); case \"\$n\" in *Error*|Qube\ Manager) echo \"\$w \$n\";; esac; done; pgrep -af /usr/bin/qubes-qube-manager | grep -v 'pgrep\|bash -c' || echo '(qubes-qube-manager not running)'; echo '## terminal log:'; cat /tmp/if3-qm-run3.log; } | $LOG"
