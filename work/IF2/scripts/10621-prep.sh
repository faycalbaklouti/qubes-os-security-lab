#!/bin/bash
D0=/srv/e2e/if2/d0; LOG=/srv/e2e/if2/logs/10621-before.log
{
echo "## $(date -u +%FT%TZ) #10621 before-run setup host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
timeout 300 $D0 'set -x; cat /proc/sys/kernel/random/boot_id; pgrep -a qubes-guid | grep -E "e2e-if2" | cut -c1-150;
qvm-run -p -u user e2e-if2-src "cat /proc/sys/kernel/random/boot_id; cd ~ && rm -f foo && ln -s /dev/null foo && printf \"hello from e2e-if2-src\n\" > regular.txt && ls -la ~ | grep -E \" foo| regular\"; rpm -q qubes-core-agent qubes-core-agent-thunar; sha256sum /usr/lib/qubes/qvm-copy-to-vm.gnome";
qvm-run -q -u user e2e-if2-src "thunar /home/user >/dev/null 2>&1 &"; sleep 12;
sudo -u user DISPLAY=:0 xdotool search --name "e2e-if2-src" getwindowname %@ getwindowgeometry %@ 2>&1 | head -12'
} 2>&1 | tee -a $LOG
/srv/e2e/if2/shot.sh 10621-before-00-thunar
