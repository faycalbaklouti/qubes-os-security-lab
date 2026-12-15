#!/bin/bash
# #193: WM-managed window must not become override-redirect; t42 guest harness + installed RPM qubes-guid started by qvm-start-daemon
source /root/e2e/L2/lib.sh
VM=e2e-l2-app; S=$B/shots/193; mkdir -p $S
hdr "qubes-gui-daemon#193 head 63761e0a605a"
rpm -q xfwm4 xorg-x11-server-Xorg
qvm-start $VM 2>/dev/null; D=$(qvm-prefs $VM xid); echo "qube $VM domid=$D"
sha256sum $B/harness/t42_guest_icccm $B/harness/t42_dom0_measure.py
qvm-run -p -u root --no-gui $VM 'cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm && systemctl stop qubes-gui-agent.service && printf "#!/bin/sh\nexit 0\n" > /tmp/stub && chmod +x /tmp/stub && mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout && echo guest-ready' < $B/harness/t42_guest_icccm
for build in gdmain gd193; do
  echo; echo "######## build $build"; gset $build
  python3 $B/harness/t42_dom0_measure.py $VM $D QVM_START_DAEMON 193-$build $S 5 2>&1 | grep -vE '^\s*$'
done
echo; echo "######## regression with the PR build: stock GUI agent, normal xterm (managed) and its Ctrl+click menu (override-redirect)"
pkill -f "qubes-guid -N $VM "; sleep 1
qvm-run -p -u root --no-gui $VM 'umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent.service; systemctl is-active qubes-gui-agent'
asuser /usr/bin/qvm-start-daemon $VM; sleep 3; pgrep -af "qubes-guid -N $VM" | cut -c1-120
qvm-run -q $VM 'xterm -geometry 70x12+150+150 -title L2E-193-regress -e "echo normal managed window; sleep 40"' & sleep 7
W=$(asuser timeout 5 xdotool search --name L2E-193-regress | head -1); echo "xterm window $W: $(asuser timeout 5 xprop -id $W _QUBES_VMNAME WM_NAME | tr '\n' ' ')"
asuser timeout 5 xwininfo -id $W | grep -E 'Override|Map State|Absolute'
bash $B/shot.sh $S/193-regress-managed.png L2E-193-regress
asuser timeout 5 xdotool windowactivate --sync $W mousemove --window $W 100 60 keydown ctrl click 1 keyup ctrl; sleep 2
M=$(asuser timeout 5 xdotool search --onlyvisible --classname xterm | while read w; do asuser timeout 3 xwininfo -id $w | grep -q 'Override Redirect State: yes' && echo $w; done | head -1)
echo "override-redirect menu window: ${M:-none}"; [ -n "$M" ] && asuser timeout 5 xwininfo -id $M | grep -E 'Override|Absolute|Width|Height'
bash $B/shot.sh $S/193-regress-or-menu.png
asuser timeout 5 xdotool key Escape; wait
restore_stock
pkill -f "qubes-guid -N $VM "; asuser /usr/bin/qvm-start-daemon $VM; pgrep -af "qubes-guid -N $VM" | cut -c1-100
