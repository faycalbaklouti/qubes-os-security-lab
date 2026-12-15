#!/bin/bash
# #280 dummyqbs: gui-agent main 2ff799a vs PR 595931b1 (fc44 RPMs) in a qube; qube Xorg CPU during a 30 fps GTK repaint, and window types on dom0
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-ga"
VM=e2e-l2-ga; S=$B/shots/280; mkdir -p $S
hdr "qubes-gui-agent-linux#280 head 595931b12e8f"
gpkgs | head -1
qvm-ls --raw-data --fields name,template | grep "^$VM|" || qvm-create -q --class AppVM --template e2e-l2-tpl --label green --property netvm="" $VM
for b in gamain ga280; do
  echo; echo "######## gui-agent $b"
  qvm-start -q $VM; sleep 3
  if [ $b = ga280 ]; then tar -C $B/rpms/ga280 -cf - . | qvm-run -p -u root --no-gui $VM 'mkdir -p /root/g && cd /root/g && tar -xf - && rpm -Uvh --oldpackage qubes-gui-agent-4*.rpm qubes-gui-agent-xfce*.rpm pipewire-qubes*.rpm 2>&1 | tail -1; systemctl restart qubes-gui-agent; sleep 5; systemctl is-active qubes-gui-agent'
    pkill -f "qubes-guid -N $VM "; sleep 1; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1; sleep 3; fi
  qvm-run -p --no-gui $VM 'rpm -q qubes-gui-agent; sha256sum /usr/lib64/xorg/modules/drivers/dummyqbs_drv.so'
  qvm-run -p --no-gui $VM 'cat > /home/user/l2e_gtkload.py' < $B/harness/l2e_gtkload.py
  qvm-run -p -q --no-gui $VM '(python3 /home/user/l2e_gtkload.py argb 200 >/dev/null 2>&1 &); (python3 /home/user/l2e_gtkload.py tray 200 >/dev/null 2>&1 &); (xterm -geometry 50x8+520+420 -title L2E-XTERM -e "sleep 200" >/dev/null 2>&1 &)'; sleep 5
  for r in 1 2 3; do
    qvm-run -p -q --no-gui $VM '(python3 /home/user/l2e_gtkload.py anim 25 >/dev/null 2>&1 &)'; sleep 3
    X0=$(qvm-run -p --no-gui $VM 'P=$(pgrep -x Xorg | head -1); awk "{print \$14+\$15}" /proc/$P/stat'); sleep 20
    X1=$(qvm-run -p --no-gui $VM 'P=$(pgrep -x Xorg | head -1); awk "{print \$14+\$15}" /proc/$P/stat')
    echo "   round $r: qube Xorg CPU over 20 s of 30 fps GTK repaint: $((X1-X0)) ticks ($(echo "scale=1; ($X1-$X0)/20" | bc)% of one CPU)"; sleep 3
  done
  qvm-run -p -q --no-gui $VM '(python3 /home/user/l2e_gtkload.py anim 30 >/dev/null 2>&1 &)'; sleep 4
  W=$(asuser timeout 5 xdotool search --name L2E-XTERM | head -1); asuser timeout 5 xdotool windowactivate --sync $W; eval $(asuser timeout 5 xdotool getwindowgeometry --shell $W)
  asuser timeout 5 xdotool mousemove $((X+60)) $((Y+40)) keydown ctrl mousedown 1; sleep 2
  echo "   windows of $VM on dom0: $(asuser timeout 5 xdotool search --name 'L2E-' | while read w; do asuser timeout 3 xdotool getwindowname $w; done | sort | tr '\n' ' ')"
  echo "   override-redirect windows (menu): $(asuser timeout 5 python3 /var/tmp/l2e/orwins.py | awk '$4>20 && $5>20' | tr '\n' ';')"
  bash $B/shot.sh $S/280-$b-windows.png
  asuser timeout 5 xdotool mouseup 1 keyup ctrl; asuser timeout 5 xdotool key Escape
  qvm-shutdown --wait $VM
done
