#!/bin/bash
# #197 perf(gui-common): read events only on a full ring. Event-channel interrupts and wakeups of dom0 qubes-guid, RPM builds, one PVH qube
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-app"
VM=e2e-l2-app; S=$B/shots/197; mkdir -p $S
hdr "qubes-gui-daemon#197 head aa2cd1409908"
install -m 755 $B/harness/xtest_input.py /var/tmp/l2e/xtest_input.py
qvm-start -q $VM 2>/dev/null
irqs(){ awk '$NF=="evtchn:qubes-guid"{sub(":","",$1); print $1}' /proc/interrupts | sort -n; }
irqsum(){ local s=0; for i in $1; do v=$(awk -v i="$i:" '$1==i{t=0; for(k=2;k<=NF;k++) if($k ~ /^[0-9]+$/) t+=$k; print t}' /proc/interrupts); s=$((s+${v:-0})); done; echo $s; }
ctx(){ awk '/voluntary_ctxt_switches/{s+=$2} END{print s}' /proc/$1/status; }
for build in gdmain gd197; do
  echo; echo "######## build $build"; gset $build
  pkill -f "qubes-guid -N $VM "; sleep 1; before=$(irqs)
  asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1; sleep 3
  GP=$(pgrep -f "qubes-guid -N $VM " | head -1); IR=$(comm -13 <(echo "$before") <(irqs) | tr '\n' ' ')
  echo "   guid pid $GP exe sha256 $(sha256sum /proc/$GP/exe | cut -c1-16); its evtchn IRQ line(s): $IR"
  qvm-run -q $VM 'xterm -geometry 80x20+60+80 -title L2E-197 -e "sleep 120"' & sleep 6
  W=$(asuser timeout 5 xdotool search --name L2E-197 | head -1); eval $(asuser timeout 5 xdotool getwindowgeometry --shell $W)
  asuser timeout 5 xdotool windowactivate --sync $W; sleep 1
  for r in 1 2 3; do
    i0=$(irqsum "$IR"); c0=$(ctx $GP); m=$(asuser python3 /var/tmp/l2e/xtest_input.py moves 3000 $((X+20)) $((Y+20)) 400 200); sleep 1; i1=$(irqsum "$IR"); c1=$(ctx $GP)
    echo "   round $r: 3000 pointer moves ($m): evtchn interrupts $((i1-i0)), guid voluntary context switches $((c1-c0))"
  done
  qvm-run -q $VM 'pkill -f L2E-197'; sleep 1
  qvm-run -q $VM 'xterm -geometry 80x20+60+80 -title L2E-197-keys -e "cat"' & sleep 6
  W=$(asuser timeout 5 xdotool search --name L2E-197-keys | head -1); asuser timeout 5 xdotool windowactivate --sync $W; sleep 1
  i0=$(irqsum "$IR"); c0=$(ctx $GP); k=$(asuser python3 /var/tmp/l2e/xtest_input.py keys 500); sleep 2; i1=$(irqsum "$IR"); c1=$(ctx $GP)
  echo "   500 key presses ($k): evtchn interrupts $((i1-i0)), guid voluntary context switches $((c1-c0))"
  bash $B/shot.sh $S/197-$build-typed.png L2E-197-keys
  echo "   guid alive: $(kill -0 $GP && echo yes)"; qvm-run -q $VM 'pkill -f L2E-197'; wait
done
restore_stock
pkill -f "qubes-guid -N $VM "; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1
