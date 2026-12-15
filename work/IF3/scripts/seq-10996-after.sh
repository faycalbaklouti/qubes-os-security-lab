#!/bin/bash
# host-side sequence for the 10996 after run (lane IF3)
cd /srv/e2e/if3
D=/root/completion-20261212/IF3
LOG="tee -a $D/run-10996-after.log"
wins() { ./d0 "for w in \$($D/u.sh xdotool search --onlyvisible --name . 2>/dev/null); do n=\$($D/u.sh xdotool getwindowname \$w 2>/dev/null); case \"\$n\" in *Error*|Qube\ Manager) echo \"\$w \$n\";; esac; done | $LOG"; }
./d0 "echo '## '\$(date -u +%FT%TZ)' click Start/Resume' | $LOG; $D/ev.sh mousemove 222 105 click 1"; sleep 4
./shot.sh 10996-after-02-first-dialog; wins
./d0 "echo '## '\$(date -u +%FT%TZ)' click OK on the top dialog' | $LOG; $D/ev.sh mousemove 763 318 click 1"; sleep 2
./shot.sh 10996-after-03-second-dialog-other-qube; wins
./d0 "echo '## '\$(date -u +%FT%TZ)' click OK on the remaining dialog' | $LOG; $D/ev.sh mousemove 763 318 click 1"; sleep 4
./shot.sh 10996-after-04-manager-still-running; wins
./d0 "{ echo '## qubes-qube-manager process:'; pgrep -af qubes-qube-manager | grep -v xfce4-terminal || echo '(none)'; echo '## terminal log:'; cat /tmp/if3-qm-run3.log; echo '## coredumpctl (last 2):'; coredumpctl list --no-pager 2>&1 | tail -2; } | $LOG"
