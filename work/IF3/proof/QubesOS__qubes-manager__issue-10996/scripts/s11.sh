set -u
D=/root/completion-20261212/IF3
L=$D/run-10996-before.log
exec > >(tee -a $L) 2>&1
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q qubes-manager python3-qubesadmin qubes-core-dom0; rpm -V qubes-manager && echo "rpm -V qubes-manager: clean"
sha256sum /usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py /usr/lib/python3.13/site-packages/qubesmanager/settings.py /usr/lib/python3.13/site-packages/qubesmanager/clone_vm.py
grep -n "self.threads_list.remove(thread)" /usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py
rm -f /tmp/if3-qm-run.log
$D/u.sh setsid xfce4-terminal --disable-server --hold --geometry=158x15+0+560 --title "terminal: qubes-qube-manager" -x bash -c 'echo "[user@dom0 ~]\$ qubes-qube-manager"; qubes-qube-manager 2>&1 | tee /tmp/if3-qm-run.log; echo "[qubes-qube-manager exited, status ${PIPESTATUS[0]}]"' > /dev/null 2>&1 < /dev/null &
sleep 12
W=$($D/u.sh xdotool search --name "^Qube Manager$" | head -1); echo "qube manager window: $W"
$D/ev.sh windowmove $W 0 30
$D/ev.sh windowsize $W 1280 520
sleep 2
$D/u.sh xdotool getwindowgeometry $W
