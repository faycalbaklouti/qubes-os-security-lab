#!/bin/bash
# qubes-issues#11356 on the real dom0 display :0. Usage: run11356.sh <label> <qubes-guid binary>
# Other qubes' guids are paused (SIGSTOP) while the root properties are bad and resumed after
# they are restored, so only this test qube's guid reads the bad values.
set -u
L=$1; BIN=$2; Q=e2e-tr2a-gui; D=/var/tmp/e2e-tr2a/out; mkdir -p $D; chmod 777 $D
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
ts(){ date -u +%H:%M:%S; }
shot(){ asuser python3 /var/tmp/e2e-tr2a/shot.py $D/$L-$1.png; }
echo "== $(ts) arm $L: $BIN sha256=$(sha256sum $BIN | cut -c1-16)"
ARGS=$(cat $D/guid-args)
qvm-run -q -u root $Q "pkill -x xterm" ; pkill -f -- "qubes-guid -N $Q " ; sleep 2
echo "$(ts) launching as user: $BIN$ARGS -f"
asuser sh -c '"$0" "$@"; echo "qubes-guid exit status: $?"' $BIN $ARGS -f > $D/guid-$L.log 2>&1 &
sleep 5
qvm-run -q $Q "xterm -geometry 62x16+120+150 -fa Monospace -fs 18 -bg lightyellow -T 'e2e-tr2a-gui test window' -e 'echo; echo \"  window of qube e2e-tr2a-gui\"; echo; echo \"  qubes-guid: $L\"; sleep 600'" &
sleep 8
asuser xprop -root _NET_WORKAREA _NET_CURRENT_DESKTOP _NET_NUMBER_OF_DESKTOPS | tee $D/props-orig-$L.txt
WA=$(sed -n 's/^_NET_WORKAREA(CARDINAL) = //p' $D/props-orig-$L.txt | tr -d ' ')
CD=$(sed -n 's/^_NET_CURRENT_DESKTOP(CARDINAL) = //p' $D/props-orig-$L.txt)
shot 1-before
MINE=$(pgrep -f -- "^$BIN -N $Q ")
echo "$(ts) qubes-guid of $Q: pid $MINE"
OTHERS=$(pgrep -x qubes-guid | grep -v -x "$MINE" | tr '\n' ' ')
echo "$(ts) pausing the other qubes' qubes-guid (SIGSTOP): $OTHERS"; [ -n "$OTHERS" ] && kill -STOP $OTHERS
echo "$(ts) \$ xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,1024,768"
asuser xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,1024,768
echo "$(ts) \$ xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2"
asuser xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2
sleep 4
asuser xprop -root _NET_WORKAREA _NET_CURRENT_DESKTOP
if kill -0 $MINE 2>/dev/null; then echo "$(ts) RESULT $L: qubes-guid of $Q still running (pid $MINE)"; else echo "$(ts) RESULT $L: qubes-guid of $Q is gone"; fi
echo "$(ts) restoring _NET_CURRENT_DESKTOP=$CD and _NET_WORKAREA=$WA"
asuser xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP $CD
asuser xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA $WA
asuser xprop -root _NET_WORKAREA _NET_CURRENT_DESKTOP
sleep 1; [ -n "$OTHERS" ] && kill -CONT $OTHERS; echo "$(ts) resumed the other qubes' qubes-guid"
sleep 3; for p in $OTHERS; do kill -0 $p 2>/dev/null || echo "WARNING other guid $p gone"; done
shot 2-after
echo "$(ts) qubes-guid processes of $Q now: $(pgrep -f -- "^$BIN -N $Q " || echo none)"
echo "-- guid stderr ($L):"; cat $D/guid-$L.log
