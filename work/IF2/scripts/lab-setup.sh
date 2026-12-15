#!/bin/bash
D0=/srv/e2e/if2/d0
LOG=/srv/e2e/if2/logs/lab-setup.log; mkdir -p /srv/e2e/if2/logs
{
echo "## $(date -u +%FT%TZ) host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
timeout 900 $D0 'set -x; cat /proc/sys/kernel/random/boot_id; mkdir -p /root/completion-20261212/IF2;
qvm-shutdown --wait --timeout 120 sys-whonix; qvm-prefs sys-whonix autostart False;
qvm-check -q e2e-if2-f44 || qvm-clone fedora-44-xfce e2e-if2-f44;
qvm-check -q e2e-if2-src || qvm-create -t e2e-if2-f44 -l red e2e-if2-src --prop netvm= --prop memory=600 --prop maxmem=1500;
qvm-check -q e2e-if2-dst || qvm-create -t e2e-if2-f44 -l blue e2e-if2-dst --prop netvm= --prop memory=600 --prop maxmem=1500;
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM | grep -E "e2e-if2|sys-"; xl info | grep free_memory;
pgrep -a Xorg; pgrep -a lightdm | head -3; who; loginctl list-sessions --no-legend'
echo "rc=$?"
} 2>&1 | tee -a $LOG
/srv/e2e/scripts/qmp.py if2 screendump /srv/e2e/if2/vm/screen0.ppm && ffmpeg -loglevel error -y -i /srv/e2e/if2/vm/screen0.ppm /srv/e2e/if2/logs/screen0.png && ls -la /srv/e2e/if2/logs/screen0.png
