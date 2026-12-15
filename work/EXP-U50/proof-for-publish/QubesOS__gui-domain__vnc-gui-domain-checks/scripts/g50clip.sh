#!/bin/bash
set -u
B=/root/e2e/EXP-U50/gui; GUI=e2e-exp-u50-gui; ATT=e2e-exp-u50-att; VAULT=e2e-exp-u50-vault
POL=/etc/qubes/policy.d/29-e2e-exp-u50.policy
UENV="runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"
G() { qvm-run -p -u root --no-gui $GUI "$1"; }
shot() { G "$UENV python3 /home/user/u50/shot.py /home/user/u50/shots/clip-$1.png >/dev/null && cat /home/user/u50/shots/clip-$1.png" > $B/clip-$1.png; }
clipfiles() { G "ls -la --time-style=+%T /run/qubes/qubes-clipboard.bin*; echo source=[\$(cat /run/qubes/qubes-clipboard.bin.source 2>/dev/null)] data=[\$(cat /run/qubes/qubes-clipboard.bin 2>/dev/null)]"; }
focus() { G "W=\$($UENV python3 /home/user/u50/focusvm.py $1) && $UENV timeout 5 xdotool windowactivate --sync \$W; sleep 0.7; A=\$($UENV timeout 5 xdotool getactivewindow); echo \"active window \$A, $1 window \$W\""; }
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
G "rpm -q qubes-gui-daemon; mkdir -p /home/user/u50/shots; chown user:user /home/user/u50/shots"
G "cat > /home/user/u50/focusvm.py" < $B/focusvm.py
qvm-run -p -u user --no-gui $VAULT "cat > /home/user/u50/clipown.py" < $B/clipown.py
qvm-run -p -u user --no-gui $ATT "cat > /home/user/u50/clipread.py" < $B/clipread.py
qvm-run -q -u user $VAULT 'DISPLAY=:0 /home/user/u50/u50att --no-call --geometry 420x260+40+120 --timeout 120 --log /home/user/u50/clip-vault.log' &
qvm-run -q -u user $ATT 'DISPLAY=:0 /home/user/u50/u50att --no-call --geometry 420x260+540+120 --timeout 120 --log /home/user/u50/clip-att.log' &
sleep 5
echo "== 1. default policy: copy in the black qube, paste in the red qube"
rm -f $POL
qvm-run -p -u user --no-gui $VAULT 'DISPLAY=:0 timeout 20 python3 /home/user/u50/clipown.py vault-secret-one 20' &
sleep 2
focus e2e-exp-u50-vault
G "$UENV timeout 5 xdotool key ctrl+shift+c"; sleep 1.5
clipfiles; shot 1-after-copy
focus e2e-exp-u50-att
G "$UENV timeout 5 xdotool key ctrl+shift+v"; sleep 1.5
clipfiles; shot 2-after-paste
qvm-run -p -u user --no-gui $ATT 'DISPLAY=:0 python3 /home/user/u50/clipread.py'
wait %3 2>/dev/null
echo "== 2. deny rule for black -> red: copy a new value, paste in the red qube"
printf 'qubes.ClipboardPaste * %s %s deny\n' $VAULT $ATT > $POL; chmod 664 $POL
qvm-run -p -u user --no-gui $VAULT 'DISPLAY=:0 timeout 20 python3 /home/user/u50/clipown.py vault-secret-two 20' &
sleep 2
focus e2e-exp-u50-vault
G "$UENV timeout 5 xdotool key ctrl+shift+c"; sleep 1.5
clipfiles
focus e2e-exp-u50-att
G "$UENV timeout 5 xdotool key ctrl+shift+v"; sleep 1.5
clipfiles; shot 3-after-denied-paste
qvm-run -p -u user --no-gui $ATT 'DISPLAY=:0 python3 /home/user/u50/clipread.py'
rm -f $POL
journalctl --since -3min --no-pager -o short-iso | grep -E "ClipboardPaste" | cut -c1-220
wait
