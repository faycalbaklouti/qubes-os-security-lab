#!/bin/bash
set -u
B=/root/e2e/EXP-U50/gui; GUI=e2e-exp-u50-gui; ATT=e2e-exp-u50-att
UENV="runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"
OUT=/home/user/u50/lock
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
qvm-run -p -u root --no-gui $GUI "rpm -q xfce4-screensaver qubes-gui-daemon; rm -rf $OUT; mkdir -p $OUT; chown user:user $OUT; cat > $OUT/plan.json; chown user:user $OUT/plan.json" < $B/lockplan.json
qvm-run -p -u user --no-gui $ATT "cat > /home/user/u50/popper.py; rm -f /home/user/u50/popper.log" < $B/popper.py
qvm-run -p -u root --no-gui $GUI "$UENV python3 /home/user/u50/u50mon.py $OUT $OUT/plan.json" > $B/lock-mon.out 2>&1 &
MON=$!
sleep 2
qvm-run -p -u root --no-gui $GUI "$UENV xfce4-screensaver-command --lock; sleep 1; $UENV xfce4-screensaver-command --query"
sleep 2
qvm-run -p -u user --no-gui $ATT "DISPLAY=:0 python3 /home/user/u50/popper.py 18 /home/user/u50/popper.log"
wait $MON
qvm-run -p -u root --no-gui $GUI "$UENV xfce4-screensaver-command --query"
qvm-run -p -u user --no-gui $ATT "cat /home/user/u50/popper.log" > $B/popper.log
tail -2 $B/popper.log
qvm-run -p -u root --no-gui $GUI "tar -C /home/user/u50 -cf - lock" > $B/lock.tar
