#!/bin/bash
cd /srv/e2e/if3
D=/root/completion-20261212/IF3
./d0 "{ echo '## R3 check: '\$(qvm-ls --raw-data --fields NAME,STATE e2e-if3-c); } | tee -a $D/regress-10996.log; cp /tmp/if3-qm-run3.log $D/10996-after-terminal.log; W=\$($D/u.sh xdotool search --name '^Qube Manager\$' | head -1); $D/ev.sh windowactivate --sync \$W key ctrl+q 2>/dev/null; sleep 2; pgrep -f /usr/bin/qubes-qube-manager || echo 'qube manager closed'; T=\$($D/u.sh xdotool search --name '^terminal: qubes-qube-manager\$' | head -1); [ -n \"\$T\" ] && $D/ev.sh windowkill \$T; true"
./d0 bash -s <<'EOF'
D=/root/completion-20261212/IF3
exec > >(tee -a $D/run-10433-after.log) 2>&1
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "$(date -u +%FT%TZ) IF3: qubes-manager 4.3.25-1.0.if3.10996 -> 4.3.25-1.0.if3.10433 (test build)" >> /root/e2e/SWAP.log
sha256sum $D/rpms/qubes-manager-4.3.25-1.0.if3.10433.fc41.noarch.rpm
rpm -Uvh --oldpackage $D/rpms/qubes-manager-4.3.25-1.0.if3.10433.fc41.noarch.rpm 2>&1 | tail -2
rpm -q qubes-manager
grep -n '"\[a-zA-Z0-9_' /usr/lib/python3.13/site-packages/qubesmanager/clone_vm.py /usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py
grep -n -B2 "self.threads_list.remove(thread)" /usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py | head -4
rm -f /tmp/if3-qm-run4.log
$D/u.sh setsid xfce4-terminal --disable-server --hold --geometry=158x11+0+580 --title "terminal: qubes-qube-manager" -x bash -c 'echo "[user@dom0 ~]\$ qubes-qube-manager"; qubes-qube-manager 2>&1 | tee /tmp/if3-qm-run4.log; echo "[qubes-qube-manager exited, status ${PIPESTATUS[0]}]"' > /dev/null 2>&1 < /dev/null &
sleep 12
W=$($D/u.sh xdotool search --name "^Qube Manager$" | head -1); echo "qube manager window: $W"
$D/ev.sh windowmove $W 0 30; $D/ev.sh windowsize $W 1280 520
T=$($D/u.sh xdotool search --name "^terminal: qubes-qube-manager$" | head -1)
$D/ev.sh windowmove $T 0 580; $D/ev.sh windowsize $T 1280 218
sleep 2
echo "## $(date -u +%FT%TZ) right-click e2e-if3.dot, Clone qube"
$D/ev.sh mousemove 80 394 click 1; sleep 0.5; $D/ev.sh click 3; sleep 1.5
$D/ev.sh mousemove 148 735 click 1; sleep 3
C=$($D/u.sh xdotool search --name "Clone qube" | head -1); echo "clone dialog: $C"; $D/u.sh xdotool getwindowgeometry $C
EOF
./shot.sh 10433-after-01-clone-dialog
