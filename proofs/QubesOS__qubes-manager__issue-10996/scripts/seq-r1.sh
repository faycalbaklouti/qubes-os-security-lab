#!/bin/bash
cd /srv/e2e/if3
D=/root/completion-20261212/IF3
LOG="tee -a $D/regress-10996.log"
wins() { ./d0 "for w in \$($D/u.sh xdotool search --onlyvisible --name . 2>/dev/null); do n=\$($D/u.sh xdotool getwindowname \$w 2>/dev/null); case \"\$n\" in *Error*|Qube\ Manager|*ettings*) echo \"\$w \$n\";; esac; done | $LOG"; }
./d0 "{ echo '## host: '\$(hostname)' boot_id='\$(cat /proc/sys/kernel/random/boot_id)' '\$(date -u +%FT%TZ); rpm -q qubes-manager; echo '## R1: single failing qube (e2e-if3-a only)'; } | $LOG; $D/ev.sh mousemove 80 334 click 1"; sleep 1
./d0 "$D/ev.sh mousemove 222 105 click 1"; sleep 4
./shot.sh 10996-regress-01-single-failure-dialog; wins
./d0 "echo '## click OK' | $LOG; $D/ev.sh mousemove 763 318 click 1"; sleep 3
./shot.sh 10996-regress-02-single-failure-closed; wins
./d0 "{ pgrep -af /usr/bin/qubes-qube-manager || echo '(qubes-qube-manager not running)'; echo '## terminal log:'; cat /tmp/if3-qm-run3.log; } | $LOG"
