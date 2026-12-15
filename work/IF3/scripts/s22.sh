set -u
D=/root/completion-20261212/IF3
exec > >(tee -a $D/run-10996-after.log) 2>&1
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
mkdir -p /root/e2e; echo "$(date -u +%FT%TZ) IF3 start: qubes-manager 4.3.25-1 -> 4.3.25-1.0.if3.10996 (test build)" >> /root/e2e/SWAP.log
sha256sum $D/rpms/qubes-manager-4.3.25-1.0.if3.10996.fc41.noarch.rpm
rpm -Uvh $D/rpms/qubes-manager-4.3.25-1.0.if3.10996.fc41.noarch.rpm 2>&1 | tail -3
rpm -q qubes-manager
sha256sum /usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py /usr/lib/python3.13/site-packages/qubesmanager/settings.py
grep -n -B1 -A2 "self.threads_list.remove(thread)" /usr/lib/python3.13/site-packages/qubesmanager/qube_manager.py
rm -f /tmp/if3-qm-run3.log
$D/u.sh setsid xfce4-terminal --disable-server --hold --geometry=158x11+0+580 --title "terminal: qubes-qube-manager" -x bash -c 'echo "[user@dom0 ~]\$ qubes-qube-manager"; qubes-qube-manager 2>&1 | tee /tmp/if3-qm-run3.log; echo "[qubes-qube-manager exited, status ${PIPESTATUS[0]}]"' > /dev/null 2>&1 < /dev/null &
sleep 12
W=$($D/u.sh xdotool search --name "^Qube Manager$" | head -1); echo "qube manager window: $W"
$D/ev.sh windowmove $W 0 30
$D/ev.sh windowsize $W 1280 520
T=$($D/u.sh xdotool search --name "^terminal: qubes-qube-manager$" | head -1); echo "terminal window: $T"
$D/ev.sh windowmove $T 0 580
$D/ev.sh windowsize $T 1280 218
sleep 2
echo "## $(date -u +%FT%TZ) select e2e-if3-a and e2e-if3-b"
$D/ev.sh mousemove 80 334 click 1
sleep 0.5
$D/ev.sh keydown ctrl mousemove 80 364 click 1 keyup ctrl
sleep 1
