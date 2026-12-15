#!/bin/bash
D0=/srv/e2e/if2/d0; LOG=/srv/e2e/if2/logs/lab-setup.log
{
echo "## $(date -u +%FT%TZ) autologin (lab-only setting) host=$(hostname)"
timeout 300 $D0 'set -x; cat /proc/sys/kernel/random/boot_id; F=/etc/lightdm/lightdm.conf; B=/root/completion-20261212/IF2/lightdm.conf.orig; [ -f $B ] || cp -a $F $B;
grep -q "^autologin-user=user" $F || sed -i "s/^\[Seat:\*\]$/[Seat:*]\nautologin-user=user\nautologin-session=xfce/" $F; grep -A2 "^\[Seat" $F;
systemctl restart lightdm; for i in $(seq 1 60); do pgrep -u user -x xfce4-session >/dev/null && break; sleep 2; done; sleep 15;
loginctl list-sessions --no-legend; pgrep -u user -a xfce4-session; pgrep -a -f qvm-start-daemon | head -3;
sudo -u user DISPLAY=:0 xset s off -dpms; sudo -u user DISPLAY=:0 xset q | grep -E "timeout|DPMS is|Monitor"'
echo "rc=$?"
} 2>&1 | tee -a $LOG
/srv/e2e/scripts/qmp.py if2 screendump /srv/e2e/if2/vm/screen2.ppm >/dev/null && ffmpeg -loglevel error -y -i /srv/e2e/if2/vm/screen2.ppm /srv/e2e/if2/logs/screen2.png && ls -la /srv/e2e/if2/logs/screen2.png
