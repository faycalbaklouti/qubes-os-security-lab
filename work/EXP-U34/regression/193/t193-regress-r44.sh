#!/bin/bash
K=/root/completion-20261212/EXP-U34/193; VM=e2e-u34-app; L=$K/t193-regress-r44.log
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) #193 normal-use check, installed build: the qube's own GUI agent and a normal xterm" > $L
{ qvm-run -p -u root --no-gui $VM 'systemctl is-active qubes-gui-agent'; pgrep -af "qubes-guid -N $VM " | cut -c1-120; } >> $L 2>&1
setsid qvm-run -q $VM 'xterm -geometry 70x12+150+150 -title L2E-193-regress -e "echo normal managed window; sleep 300"' > /dev/null 2>&1 < /dev/null &
echo "$(date -u +%T) xterm started in $VM; expected: override_redirect=0, parent_is_root=False (framed by xfwm4)" >> $L
DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority python3 $K/find-win.py L2E-193-regress 300 >> $L 2>&1
echo "find-win exit $?" >> $L
echo WINDOW_CHECK_DONE >> $L
