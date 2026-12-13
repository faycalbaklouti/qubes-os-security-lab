set -u
D=/root/completion-20261212/IF3
exec > >(tee -a $D/run-10433-before.log) 2>&1
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
coredumpctl info 7776 --no-pager 2>&1 | grep -E "PID|UID|Signal|Command Line|Executable|Timestamp" | head -8 >> $D/run-10996-before.log
cp /tmp/if3-qm-run.log $D/10996-before-terminal.log
rpm -q qubes-manager; rpm -V qubes-manager && echo "rpm -V qubes-manager: clean"
grep -n '"\[a-zA-Z0-9_' /usr/lib/python3.13/site-packages/qubesmanager/clone_vm.py /usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py
qvm-check -q e2e-if3.dot 2>/dev/null || qvm-create --class AppVM --label green e2e-if3.dot
qvm-prefs e2e-if3.dot netvm ''
qvm-ls --raw-data --fields NAME,STATE,CLASS e2e-if3.dot
OLDT=$($D/u.sh xdotool search --name "^terminal: qubes-qube-manager$" | head -1); [ -n "$OLDT" ] && $D/ev.sh windowkill $OLDT
rm -f /tmp/if3-qm-run2.log
$D/u.sh setsid xfce4-terminal --disable-server --hold --geometry=158x11+0+580 --title "terminal: qubes-qube-manager" -x bash -c 'echo "[user@dom0 ~]\$ qubes-qube-manager"; qubes-qube-manager 2>&1 | tee /tmp/if3-qm-run2.log; echo "[qubes-qube-manager exited, status ${PIPESTATUS[0]}]"' > /dev/null 2>&1 < /dev/null &
sleep 12
W=$($D/u.sh xdotool search --name "^Qube Manager$" | head -1); echo "qube manager window: $W"
$D/ev.sh windowmove $W 0 30
$D/ev.sh windowsize $W 1280 520
sleep 2
