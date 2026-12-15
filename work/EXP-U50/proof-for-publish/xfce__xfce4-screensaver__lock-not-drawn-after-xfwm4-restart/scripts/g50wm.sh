#!/bin/bash
set -u
B=/root/e2e/EXP-U50/gui; GUI=e2e-exp-u50-gui; ATT=e2e-exp-u50-att; VAULT=e2e-exp-u50-vault
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
qvm-run -p -u user --no-gui $VAULT 'mkdir -p /home/user/u50 && cat > /home/user/u50/u50att && chmod 755 /home/user/u50/u50att' < $B/u50att
qvm-run -q -u user $ATT 'DISPLAY=:0 /home/user/u50/u50att --no-call --geometry 420x260+40+80 --timeout 40 --log /home/user/u50/wm-att.log' &
qvm-run -q -u user $VAULT 'DISPLAY=:0 /home/user/u50/u50att --no-call --geometry 420x260+540+80 --timeout 40 --log /home/user/u50/wm-vault.log' &
sleep 5
qvm-run -p -u root --no-gui $GUI "cat > /home/user/u50/g50wm.py" < $B/g50wm.py
qvm-run -p -u root --no-gui $GUI "rm -rf /home/user/u50/wm && python3 /home/user/u50/g50wm.py /home/user/u50/wm SEGV 14 && tail -4 /home/user/u50/wm/wm.log; grep -E 'kill' /home/user/u50/wm/wm.log; journalctl -b --since -1min --no-pager -o cat -g 'xfwm4|xfce4-session' | tail -8"
qvm-run -p -u root --no-gui $GUI "tar -C /home/user/u50 -cf - wm" > $B/wm.tar
wait
