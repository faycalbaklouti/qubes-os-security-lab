#!/bin/bash
cd /srv/e2e/if3
D=/root/completion-20261212/IF3
LOG="tee -a $D/run-10433-after.log"
RLOG="tee -a $D/regress-10433.log"
./d0 "echo '## '\$(date -u +%FT%TZ)' click OK on Success' | $LOG; $D/ev.sh mousemove 720 394 click 1"; sleep 2
./d0 "echo '## '\$(date -u +%FT%TZ)' type e2e-if3. in the search box' | $LOG; $D/ev.sh mousemove 222 158 click 1; sleep 0.5; $D/ev.sh type --delay 150 e2e-if3.; sleep 1.5"
./shot.sh 10433-after-04-search-keeps-dot
./d0 "{ echo '## host: '\$(hostname)' boot_id='\$(cat /proc/sys/kernel/random/boot_id)' '\$(date -u +%FT%TZ); rpm -q qubes-manager; echo '## R1: clear search (Escape), clone dialog for e2e-if3-a, type a name over the selection, then try invalid characters'; } | $RLOG; $D/ev.sh key Escape; sleep 1; $D/ev.sh mousemove 80 334 click 1; sleep 0.5; $D/ev.sh click 3; sleep 1.5"
./shot.sh 10433-regress-01-context-menu-e2e-if3-a
