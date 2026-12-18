#!/bin/bash
set -u
D=/root/e2e/ARCH-XORG26-20261218
F=e2e-archxorg26-fix
RP=e2e-archxorg26-repro
POL=/etc/qubes/policy.d/29-e2e-archxorg26.policy
BID=$(cat /proc/sys/kernel/random/boot_id)
sp=$(pgrep -u user -x xfce4-session | head -1)
eval "$(tr '\0' '\n' < /proc/"$sp"/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | sed 's/^/export /')"
U() { su user -s /bin/bash -c "DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY DBUS_SESSION_BUS_ADDRESS=$DBUS_SESSION_BUS_ADDRESS XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR $1"; }
win() {
  for i in $(seq 1 90); do
    for w in $(U "timeout 5 xdotool search --onlyvisible --class '^$1'" 2>/dev/null); do
      n=$(U "timeout 5 xdotool getwindowname $w" 2>/dev/null)
      if printf '%s' "$n" | grep -q -E "$2"; then echo "$w"; return 0; fi
    done
    sleep 1
  done
  return 1
}
ssq() { U 'timeout 5 xfce4-screensaver-command -q' 2>&1 | head -1; }
hdr() { echo; echo "######## $1 ($(date -u +%FT%TZ))"; }
exec 9>/root/e2e/LOCK.display
echo "$(date -u +%FT%TZ) waiting for LOCK.display"
flock -w 7200 9 || { echo "LOCK.display timeout"; exit 1; }
echo "$(date -u +%FT%TZ) LOCK.display taken"
echo "$(date -u +%FT%TZ) ARCH-XORG26-20261218 START: GUI checks (second run) of throwaway Arch qubes e2e-archxorg26-fix and -repro on :0 (app windows, xdotool input, clipboard with $POL allowing qubes.ClipboardPaste only from e2e-archxorg26-fix to itself, full-screen screenshots), holding LOCK.display, no dom0 package change (boot_id $BID)" >> /root/e2e/SWAP.log
SID=$(loginctl list-sessions --no-legend | awk '$3=="user" && $4=="seat0"{print $1}' | head -1)
S0=$(ssq); echo "screensaver at start: $S0"
LOCKED=0; case "$S0" in *"is active"*) LOCKED=1;; esac
if [ "$LOCKED" = 1 ]; then loginctl unlock-session "$SID"; sleep 3; U 'timeout 5 xfce4-screensaver-command -d' > /dev/null 2>&1; sleep 2; echo "after loginctl unlock-session $SID: $(ssq)"; fi
case "$(ssq)" in *"is active"*) echo "screen still locked: stop"; flock -u 9; exit 3;; esac
U 'timeout 5 xset s reset' > /dev/null 2>&1
printf 'qubes.ClipboardPaste * e2e-archxorg26-fix e2e-archxorg26-fix allow\n' > $POL
for q in $F $RP; do timeout 300 qvm-start $q > /dev/null 2>&1; echo "$q: $(qvm-check --running $q 2>&1)"; timeout 60 qvm-run -p -u user $q 'cat > /home/user/xorg26-check.sh; chmod +x /home/user/xorg26-check.sh' < $D/xorg26-check.sh; done
sleep 10
rm -f /tmp/archxorg26-before.png; U "timeout 20 xfce4-screenshooter -f -s /tmp/archxorg26-before.png" > /dev/null 2>&1; mv /tmp/archxorg26-before.png $D/gui2-before.png 2>/dev/null

hdr "fix: a terminal and xev in the qube with qubes-vm-gui 4.3.21 rebuilt from #282, on xorg-server 26.1.0-4"
( timeout 900 qvm-run -q -u user $F 'xfce4-terminal --geometry 96x16+20+60 --hide-menubar --title=xorg26-check -x /home/user/xorg26-check.sh' > /dev/null 2>&1 & )
( timeout 900 qvm-run -q -u user $F 'xev -geometry 420x260+560+440 > /tmp/xev.log 2>&1' > /dev/null 2>&1 & )
TW=$(win "$F" '^xorg26-check$') && echo "terminal window: $TW ($(U "timeout 5 xdotool getwindowname $TW"))" || echo "terminal window: NOT FOUND"
XW=$(win "$F" '^Event Tester$') && echo "xev window: $XW ($(U "timeout 5 xdotool getwindowname $XW"))" || echo "xev window: NOT FOUND"
[ -n "$XW" ] && U "timeout 5 xdotool getwindowgeometry $XW"
sleep 2
hdr "keyboard: type qubes into the xev window"
U "timeout 10 xdotool windowactivate --sync $XW"; sleep 1
echo "active window: $(U 'timeout 5 xdotool getactivewindow getwindowname')"
U "timeout 20 xdotool type --delay 150 qubes"; sleep 1
hdr "mouse: move into the xev window and click button 1"
U "timeout 10 xdotool mousemove --window $XW 120 90"; sleep 1
U "timeout 10 xdotool click 1"; sleep 1
hdr "resize: set the xev window to 640x380"
U "timeout 10 xdotool windowsize $XW 640 380"; sleep 3
U "timeout 5 xdotool getwindowgeometry $XW"
hdr "clipboard: copy out of the qube (Ctrl+Shift+C)"
timeout 30 qvm-run -p -u user $F "printf clip-from-arch-xorg26 | xclip -selection clipboard > /dev/null 2>&1"; echo "xclip set rc=$?"
echo "qube clipboard: '$(timeout 20 qvm-run -p -u user $F 'xclip -o -selection clipboard' 2>&1)'"
U "timeout 10 xdotool windowactivate --sync $XW"; sleep 1
U "timeout 10 xdotool key ctrl+shift+c"; sleep 3
echo "dom0 global clipboard: '$(cat /var/run/qubes/qubes-clipboard.bin 2>&1)' from '$(cat /var/run/qubes/qubes-clipboard.bin.source 2>&1)'"
hdr "clipboard: paste back into the qube (Ctrl+Shift+V) after overwriting the qube's own clipboard"
timeout 30 qvm-run -p -u user $F "printf overwritten-in-qube | xclip -selection clipboard > /dev/null 2>&1"; echo "xclip set rc=$?"
echo "qube clipboard before paste: '$(timeout 20 qvm-run -p -u user $F 'xclip -o -selection clipboard' 2>&1)'"
U "timeout 10 xdotool windowactivate --sync $XW"; sleep 1
U "timeout 10 xdotool key ctrl+shift+v"; sleep 3
echo "qube clipboard after paste: '$(timeout 20 qvm-run -p -u user $F 'xclip -o -selection clipboard' 2>&1)'"
echo "dom0 global clipboard after paste: '$(cat /var/run/qubes/qubes-clipboard.bin 2>&1)'"
hdr "screenshot of the whole dom0 screen"
U "timeout 5 xdotool windowactivate --sync $TW" > /dev/null 2>&1; sleep 2
rm -f /tmp/archxorg26-fix.png; U "timeout 20 xfce4-screenshooter -f -s /tmp/archxorg26-fix.png" 2>&1 | head -3
mv /tmp/archxorg26-fix.png $D/fix-screen.png 2>/dev/null && ls -la $D/fix-screen.png
hdr "xev events seen in the qube"
timeout 30 qvm-run -p -u user $F 'cat /tmp/xev.log' > $D/fix-xev.log
echo "KeyPress: $(grep -c '^KeyPress' $D/fix-xev.log)  keysyms: $(grep -A2 '^KeyPress' $D/fix-xev.log | grep -o 'keysym 0x[0-9a-f]*, [a-zA-Z_]*' | sed 's/.*, //' | tr '\n' ' ')"
echo "ButtonPress: $(grep -c '^ButtonPress' $D/fix-xev.log)  $(grep -A2 '^ButtonPress' $D/fix-xev.log | grep -o 'button [0-9]*' | head -2 | tr '\n' ' ')"
echo "MotionNotify: $(grep -c '^MotionNotify' $D/fix-xev.log)"
echo "ConfigureNotify sizes: $(grep -A2 '^ConfigureNotify' $D/fix-xev.log | grep -o 'width [0-9]*, height [0-9]*' | sort -u | tr '\n' ';')"
timeout 30 qvm-run -p -u user $F 'pkill -x xev; pkill -x xfce4-terminal; pkill -x xclip; pkill -f xorg26-check; true'

hdr "workaround qube (IgnorePkg, xorg-server 21.1.26 kept): does an app window open and draw?"
( timeout 900 qvm-run -q -u user $RP 'xfce4-terminal --geometry 96x16+20+60 --hide-menubar --title=ignorepkg-check -x /home/user/xorg26-check.sh' > /dev/null 2>&1 & )
RW=$(win "$RP" '^ignorepkg-check$') && echo "terminal window: $RW ($(U "timeout 5 xdotool getwindowname $RW"))" || echo "terminal window: NOT FOUND"
sleep 3
rm -f /tmp/archxorg26-ignorepkg.png; U "timeout 20 xfce4-screenshooter -f -s /tmp/archxorg26-ignorepkg.png" 2>&1 | head -3
mv /tmp/archxorg26-ignorepkg.png $D/ignorepkg-screen.png 2>/dev/null && ls -la $D/ignorepkg-screen.png
timeout 30 qvm-run -p -u user $RP 'pkill -x xfce4-terminal; pkill -f xorg26-check; true'

rm -f $POL; echo "policy file removed: $([ -e $POL ] && echo no || echo yes)"
for q in $F $RP; do timeout 300 qvm-shutdown --wait $q > /dev/null 2>&1; echo "$q: $(qvm-check --running $q 2>&1)"; done
if [ "$LOCKED" = 1 ]; then loginctl lock-session "$SID"; sleep 2; echo "session locked again: $(ssq)"; fi
echo "$(date -u +%FT%TZ) ARCH-XORG26-20261218 END: GUI checks (second run) done, test windows closed, $POL removed, qubes shut down, screen lock state restored, LOCK.display released (boot_id $BID)" >> /root/e2e/SWAP.log
flock -u 9
echo "== done $(date -u +%FT%TZ)"
