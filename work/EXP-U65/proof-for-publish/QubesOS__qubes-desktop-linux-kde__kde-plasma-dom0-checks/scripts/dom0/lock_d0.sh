#!/bin/bash
# dom0 side of the KDE lock check: the red qube re-maps a green override-redirect popup once a second for 75 s.
set -u
O=/root/completion-20261212/EXP-U65/lock
mkdir -p $O
B=/root/completion-20261212/EXP-U65/prompt
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q kscreenlocker plasma-workspace qubes-gui-daemon kwin-x11
qvm-run -p -u user untrusted 'cat > /home/user/u50/popper.py && rm -f /home/user/u50/popper.log' < $B/popper.py
(qvm-run -q -u user untrusted 'DISPLAY=:0 python3 /home/user/u50/popper.py 75 /home/user/u50/popper.log 360x160+460+520' >/dev/null 2>&1 &)
echo "POPPER_STARTED $(date -u +%FT%TZ)"
