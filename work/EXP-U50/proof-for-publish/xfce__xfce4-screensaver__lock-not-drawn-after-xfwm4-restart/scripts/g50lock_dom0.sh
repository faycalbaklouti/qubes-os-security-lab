#!/bin/bash
set -u
exec 9>/root/e2e/LOCK.display
flock -n 9 || { echo "display lock busy, not running"; exit 1; }
UENV="runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"
S=/var/tmp/e2e-exp-u50/lockdom0
mkdir -p $S && cp /root/e2e/EXP-U50/gui/shot.py $S/ && chown -R user:user $S
bright() { python3 -c "from PIL import Image, ImageStat; print('$1 mean brightness', round(sum(ImageStat.Stat(Image.open('$S/$1.png').convert('RGB')).mean)/3, 1))"; }
saver() { pgrep -f '^xfce4-screensaver$'; }
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm $(cat /sys/kernel/mm/ksm/run) $(date -u +%FT%TZ)"
echo "$(date -u +%FT%TZ) EXP-U50 display note: xfce4-screensaver was not running in dom0 at 15:04; started one for a lock + xfwm4 restart comparison, stopped again at the end" >> /root/e2e/SWAP.log
rpm -q xfce4-screensaver xfwm4 xorg-x11-server-Xorg
[ -n "$(saver)" ] || { setsid -f $UENV xfce4-screensaver > /dev/null 2>&1 < /dev/null 9>&-; sleep 3; }
echo "xfce4-screensaver pid $(saver)"
P0=$(pgrep -x xfwm4); echo "xfwm4 pid $P0"
$UENV xfce4-screensaver-command --lock; sleep 4
$UENV xfce4-screensaver-command --query | head -1
$UENV python3 $S/shot.py $S/d1-locked.png >/dev/null; bright d1-locked
kill -SEGV $P0; sleep 2
P1=$(pgrep -x xfwm4)
[ -n "$P1" ] || { echo "xfwm4 not restarted within 2 s; starting it"; setsid -f $UENV xfwm4 --replace > /dev/null 2>&1 < /dev/null 9>&-; sleep 2; P1=$(pgrep -x xfwm4); }
echo "xfwm4 pid after: $P1 ($(tr '\0' ' ' < /proc/$P1/cmdline))"
sleep 2
$UENV python3 $S/shot.py $S/d2-locked-after-wm-restart.png >/dev/null; bright d2-locked-after-wm-restart
sleep 6
$UENV python3 $S/shot.py $S/d3-locked-10s-after-wm-restart.png >/dev/null; bright d3-locked-10s-after-wm-restart
$UENV xfce4-screensaver-command --query | head -1
for p in $(saver); do kill $p; done; pkill -f 'runuser -u user -- env .* xfce4-screensaver$'; sleep 2
echo "xfce4-screensaver after stop: [$(saver)] xfwm4: $(pgrep -x xfwm4)"
$UENV python3 $S/shot.py $S/d4-restored.png >/dev/null; bright d4-restored
echo "$(date -u +%FT%TZ) EXP-U50 display note: done; xfce4-screensaver not running (as found), xfwm4 $(pgrep -x xfwm4) running under the session manager, screen unlocked" >> /root/e2e/SWAP.log
