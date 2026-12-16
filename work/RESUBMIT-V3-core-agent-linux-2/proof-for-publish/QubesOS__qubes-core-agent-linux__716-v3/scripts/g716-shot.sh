#!/bin/bash
# One whole-screen screenshot of the copy of a symlink to /dev/null, as Thunar runs it, for
# QubesOS/qubes-core-agent-linux#716. The dialog window of the source qube (if any) is moved into a free part
# of the shared dom0 screen first. Run under flock /root/e2e/LOCK.display. usage: g716-shot.sh <label> <template>
set -u
. /root/e2e/RV3CAL2/lib.sh
LABEL=$1 ST=$2
SRC=$P-src
S=/var/tmp/$P-shots; mkdir -p $S; chmod 777 $S
X() { runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority timeout 10 "$@"; }
gone $SRC
say "screenshot run $LABEL: source template $ST"
qvm-create -q -C AppVM -t "$ST" -l red --prop netvm= $SRC
start $SRC
r $SRC 'rpm -q qubes-core-agent; sha256sum /usr/lib/qubes/qvm-copy-to-vm.gnome'
qvm-run -q -p -u user $SRC 'ln -sf /dev/null /home/user/foo; ls -l /home/user/foo'
qvm-run -q $SRC "bash -c '/usr/lib/qubes/qvm-actions.sh copy /home/user/foo; echo rc=\$? > /tmp/rc'" &
sleep 12
W=$(X xdotool search --name "^\[$SRC\] " | head -1)
if [ -n "$W" ]; then
    echo "window of $SRC: $(X xdotool getwindowname "$W")"
    X xdotool windowmove "$W" 560 470
    X xdotool windowactivate "$W" 2>/dev/null
    sleep 2
else
    echo "no window of $SRC on screen"
fi
X gm import -window root "$S/$LABEL-copy-foo.png" && echo "screenshot $S/$LABEL-copy-foo.png"
r $SRC 'pgrep -a zenity || echo "(no zenity)"; pkill zenity; true'
wait
r $SRC 'cat /tmp/rc'
gone $SRC
say "end $LABEL"
