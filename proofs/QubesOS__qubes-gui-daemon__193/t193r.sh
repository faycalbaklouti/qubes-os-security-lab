#!/bin/bash
# #193 regression rerun: PR build, stock GUI agent; managed xterm keeps its frame, xterm's Ctrl+click menu (override-redirect) still shows
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-app"
VM=e2e-l2-app; S=$B/shots/193; mkdir -p $S
hdr "qubes-gui-daemon#193 head 63761e0a605a, regression"
qvm-start -q $VM 2>/dev/null
qvm-run -p -u root --no-gui $VM 'mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout && umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl is-active qubes-gui-agent || systemctl start qubes-gui-agent; systemctl is-active qubes-gui-agent'
gset gd193
pkill -f "qubes-guid -N $VM "; sleep 1; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1; sleep 3
GP=$(pgrep -f "qubes-guid -N $VM " | head -1); echo "guid pid $GP sha256 $(sha256sum /proc/$GP/exe | cut -c1-16)"
qvm-run -q $VM 'xterm -geometry 70x12+150+150 -title L2E-193-regress -e "echo normal managed window; sleep 60"' & sleep 7
W=$(asuser timeout 5 xdotool search --name L2E-193-regress | head -1)
echo "xterm window: $(asuser timeout 5 xprop -id $W _QUBES_VMNAME WM_NAME | tr '\n' ' ')"; asuser timeout 5 xdotool getwindowgeometry $W
echo "override-redirect windows before the click: $(asuser timeout 5 python3 /var/tmp/l2e/orwins.py | awk '$4>20 && $5>20' | wc -l)"
bash $B/shot.sh $S/193-regress-managed.png
asuser timeout 5 xdotool windowactivate --sync $W; eval $(asuser timeout 5 xdotool getwindowgeometry --shell $W)
asuser timeout 5 xdotool mousemove $((X+100)) $((Y+60)) keydown ctrl mousedown 1; sleep 2
echo "override-redirect windows with the menu open (id x y w h):"; asuser timeout 5 python3 /var/tmp/l2e/orwins.py | awk '$4>20 && $5>20' | sed 's/^/   /'
bash $B/shot.sh $S/193-regress-or-menu.png
asuser timeout 5 xdotool mouseup 1 keyup ctrl; sleep 0.5; asuser timeout 5 xdotool key Escape
echo "guid alive: $(kill -0 $GP && echo yes)"; qvm-run -q $VM 'pkill -f L2E-193'; wait
restore_stock
pkill -f "qubes-guid -N $VM "; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1
