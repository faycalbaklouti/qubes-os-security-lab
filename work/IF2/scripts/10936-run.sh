#!/bin/bash
# usage: 10936-run.sh <label>   (dom0 side runs under script(1) so it has a real terminal, like a user's)
L=/srv/e2e/if2/logs/10936-$1.log
{
echo "## $(date -u +%FT%TZ) #10936 run '$1' host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
timeout 300 /srv/e2e/if2/d0 'echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-core-dom0-linux qubes-utils-libs; echo "--- receiver e2e-if2-dst:"; qvm-run -p -u root e2e-if2-dst "rpm -q qubes-utils-libs qubes-core-agent; sha256sum /usr/lib64/libqubes-rpc-filecopy.so.2*; rm -rf /home/user/QubesIncoming/dom0"
echo "--- dom0, as user in a terminal:"
sudo -u user bash -c "
T=/tmp/if2-t10936; rm -rf \$T; mkdir -p \$T/user/.local/share/applications \$T/user/Desktop
printf \"[Desktop Entry]\nName=Terminal\n\" > \$T/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop
ln -s \$T/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop \$T/user/Desktop/Terminal.desktop
cd \$T; find user -printf \"%y %p %l\n\" | sort
echo \"\$ qvm-copy-to-vm e2e-if2-dst user\"
script -qec \"qvm-copy-to-vm e2e-if2-dst user\" /dev/null | tr -d \"\r\"; echo \"exit status: \${PIPESTATUS[0]}\""
echo "--- what arrived in the receiver:"; qvm-run -p -u user e2e-if2-dst "cd ~/QubesIncoming/dom0 2>/dev/null && find . -printf \"%y %p %l\n\" | sort || echo nothing"'
} 2>&1 | tee -a $L
