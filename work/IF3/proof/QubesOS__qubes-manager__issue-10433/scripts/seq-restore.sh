#!/bin/bash
cd /srv/e2e/if3
D=/root/completion-20261212/IF3
./d0 "cp /tmp/if3-qm-run4.log $D/10433-after-terminal.log 2>/dev/null; W=\$($D/u.sh xdotool search --name '^Qube Manager\$' | head -1); [ -n \"\$W\" ] && $D/ev.sh windowactivate --sync \$W key ctrl+q 2>/dev/null; sleep 2; T=\$($D/u.sh xdotool search --name '^terminal: qubes-qube-manager\$' | head -1); [ -n \"\$T\" ] && $D/ev.sh windowkill \$T; true"
./d0 bash -s <<'EOF'
D=/root/completion-20261212/IF3
exec > >(tee -a $D/restore.log) 2>&1
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
pgrep -af /usr/bin/qubes-qube-manager | grep -v pgrep || echo "qube manager not running"
rpm -K $D/rpms/qubes-manager-4.3.25-1.fc41.noarch.rpm
rpm -Uvh --oldpackage $D/rpms/qubes-manager-4.3.25-1.fc41.noarch.rpm 2>&1 | tail -2
rpm -q qubes-manager; rpm -V qubes-manager && echo "rpm -V qubes-manager: clean"
sha256sum /usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py /usr/lib/python3.13/site-packages/qubesmanager/settings.py /usr/lib/python3.13/site-packages/qubesmanager/clone_vm.py
echo "$(date -u +%FT%TZ) IF3 end: qubes-manager back to 4.3.25-1.fc41 (official RPM), rpm -V clean" >> /root/e2e/SWAP.log
cat /root/e2e/SWAP.log
EOF
mkdir -p work/dom0-logs
./d0 "cd $D && tar cf - --exclude=rpms ." | tar xf - -C work/dom0-logs
ls -la work/dom0-logs
