#!/bin/bash
# usage: 10936-gui.sh <label> : run qvm-copy-to-vm in the dom0 desktop session so dom0's own error dialog shows, screenshot, close it
L=/srv/e2e/if2/logs/10936-gui-$1.log
{
echo "## $(date -u +%FT%TZ) #10936 dom0 GUI run '$1'"
timeout 120 /srv/e2e/if2/d0 'qvm-run -p -u root e2e-if2-dst "rpm -q qubes-utils-libs; rm -rf /home/user/QubesIncoming/dom0";
sudo -u user bash -c "T=/tmp/if2-t10936; rm -rf \$T; mkdir -p \$T/user/.local/share/applications \$T/user/Desktop; printf \"[Desktop Entry]\nName=Terminal\n\" > \$T/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop; ln -s \$T/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop \$T/user/Desktop/Terminal.desktop"
sudo -u user DISPLAY=:0 bash -c "cd /tmp/if2-t10936; setsid nohup qvm-copy-to-vm e2e-if2-dst user >/tmp/if2-10936-gui.out 2>&1 </dev/null &"; sleep 10'
} 2>&1 | tee -a $L
/srv/e2e/if2/shot.sh 10936-$1-dom0-dialog | tee -a $L
timeout 60 /srv/e2e/if2/d0 'pkill -u user -x zenity; sleep 2; echo "--- qvm-copy-to-vm output:"; cat /tmp/if2-10936-gui.out' 2>&1 | tee -a $L
