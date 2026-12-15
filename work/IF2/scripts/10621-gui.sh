#!/bin/bash
# usage: 10621-gui.sh <label> <x> <y> <menu_x> <menu_y> : Thunar right-click on foo, click "Copy to other qube", screenshots
L=/srv/e2e/if2/logs/10621-$1.log; D0=/srv/e2e/if2/d0
{
echo "## $(date -u +%FT%TZ) #10621 Thunar run '$1' host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
timeout 120 $D0 'echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"; qvm-run -p -u user e2e-if2-src "cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent qubes-core-agent-thunar; sha256sum /usr/lib/qubes/qvm-copy-to-vm.gnome; ls -la ~/foo"'
timeout 60 $D0 "sudo -u user DISPLAY=:0 xdotool mousemove $2 $3 click 1; sleep 1; sudo -u user DISPLAY=:0 xdotool mousemove $2 $3 click 3; sleep 2"
} 2>&1 | tee -a $L
/srv/e2e/if2/shot.sh 10621-$1-01-context-menu | tee -a $L
{
timeout 60 $D0 "T0=\$(date +%s); sudo -u user DISPLAY=:0 xdotool mousemove $4 $5 click 1; sleep 8; echo 'dom0 journal qrexec/policy since click:'; journalctl --since @\$T0 --no-pager -o short-iso | grep -i -E 'qrexec|policy|Filecopy' | tail -5; echo '(end journal)'; qvm-run -p -u user e2e-if2-src 'pgrep -a zenity || echo no zenity process'"
} 2>&1 | tee -a $L
/srv/e2e/if2/shot.sh 10621-$1-02-after-click | tee -a $L
