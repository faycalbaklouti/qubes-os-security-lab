#!/bin/bash
# #191: qubes-guid -p PROP=c:... parsing, stock(main merge-base) vs PR head, live dom0 :0 with qube e2e-l2-app
source /root/e2e/L2/lib.sh
VM=e2e-l2-app; S=$B/shots/191; mkdir -p $S
hdr "qubes-gui-daemon#191 head c61820dec999"
qvm-start $VM 2>/dev/null; qvm-run -p -u root $VM 'rpm -q qubes-gui-agent' 
D=$(qvm-prefs $VM xid); echo "qube $VM domid=$D"
VALS=$(seq -s, 1 1000)
guid_run(){ # $1 tag, $2 -p value ; runs guid in foreground for 12 s
  pkill -f "qubes-guid -N $VM " ; sleep 1
  ( asuser timeout 25 /usr/bin/qubes-guid -f -N $VM -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.$D -d $D -p "$2" > $B/logs/191-$1.guid.log 2>&1; echo "exit=$?" >> $B/logs/191-$1.guid.log ) &
  sleep 4
  qvm-run -q $VM 'xterm -geometry 60x8+80+80 -title L2E-191 -e "echo cardinal test; sleep 15" 2>/dev/null || xfce4-terminal --geometry 60x8+80+80 -T L2E-191 -x sh -c "echo cardinal test; sleep 15"' &
  sleep 6
  W=$(asuser timeout 5 xdotool search --name 'L2E-191' | head -1)
  if [ -n "$W" ]; then
     P=$(asuser timeout 5 xprop -id $W _L2E_CARD | cut -c1-200); N=$(asuser timeout 5 xprop -id $W _L2E_CARD | tr ',' '\n' | wc -l)
     echo "   window $W of $VM is shown; _L2E_CARD has $N values: $P"
     bash $B/shot.sh $S/191-$1.png 'L2E-191'
  else echo "   no window of $VM on :0"; bash $B/shot.sh $S/191-$1.png; fi
  wait
  echo "   qubes-guid output:"; sed 's/^/     /' $B/logs/191-$1.guid.log | tail -6
}
mkdir -p $B/logs
for build in gdmb9d1 gd191; do
  echo; echo "######## build $build"; gset $build
  echo "-- case A: valid list of 1000 cardinals"; guid_run $build-valid "_L2E_CARD=c:$VALS"
  echo "-- case B: empty element (c:1,,2)"; guid_run $build-empty "_L2E_CARD=c:1,,2"
  echo "-- case C: normal property 3 values"; guid_run $build-small "_L2E_CARD=c:7,8,9"
done
echo; echo "######## regression: patched build, guid started the normal way by qvm-start-daemon (no -p)"
pkill -f "qubes-guid -N $VM "; sleep 1; asuser /usr/bin/qvm-start-daemon $VM; sleep 2; pgrep -af "qubes-guid -N $VM" | cut -c1-150
qvm-run -q $VM 'xterm -geometry 60x8+80+80 -title L2E-191-regress -e "sleep 10"' & sleep 6; bash $B/shot.sh $S/191-regression-gd191.png 'L2E-191-regress'; wait
restore_stock
pkill -f "qubes-guid -N $VM "; asuser /usr/bin/qvm-start-daemon $VM; pgrep -af "qubes-guid -N $VM" | cut -c1-120
