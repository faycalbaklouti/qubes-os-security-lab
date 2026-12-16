#!/bin/bash
# QubesOS/qubes-core-agent-linux#716 in a bare-metal Qubes OS 4.3.2 dom0 with its real display :0.
# Runs what Thunar's "Copy to other qube" and "Move to other qube" run (qvm-actions.sh) in a source
# qube on the template under test and takes whole-screen screenshots of dom0's root window.
# Run under flock /root/e2e/LOCK.display. usage: g716.sh <label> <source-template>
set -u
. /root/e2e/RV3CAL2/lib.sh
LABEL=$1 ST=$2
SRC=$P-src DST=$P-dst
S=/var/tmp/$P-shots; mkdir -p $S; chmod 777 $S
shot() { runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority timeout 10 gm import -window root "$S/$LABEL-$1.png" && echo "screenshot $S/$LABEL-$1.png"; }
gui() { qvm-run -q "$SRC" "bash -c '$1; echo rc=\$? > /tmp/rc'" & sleep "${2:-10}"; }
dialogs() { r $SRC 'pgrep -a zenity || echo "(no zenity)"; pgrep -a kdialog || true'; }
finish() { r $SRC 'pkill zenity; pkill kdialog; true'; wait; echo "$(r $SRC 'cat /tmp/rc 2>/dev/null; rm -f /tmp/rc')"; }
gone $SRC $DST
say "run $LABEL: source template $ST"
rpm -q qubes-core-dom0 qubes-gui-daemon
qvm-create -q -C AppVM -t "$ST" -l red --prop netvm= $SRC
qvm-create -q -C AppVM -t fedora-44-xfce -l blue --prop netvm= $DST
start $SRC; start $DST
r $SRC 'rpm -q qubes-core-agent zenity; sha256sum /usr/lib/qubes/qvm-copy-to-vm.gnome; rpm -q kdialog 2>&1 | tail -1'
qvm-run -q -p -u user $SRC 'cd; ln -sf /dev/null foo; echo hello > regular.txt; printf data > "$(printf "tab\tname.txt")"; ls -l foo
printf "%s\n" "exec /usr/lib/qubes/qvm-actions.sh copy \"/home/user/\$(printf \"tab\\\\tname.txt\")\"" > copytab.sh; cat copytab.sh'
T0=$(date '+%F %T')

say "copy of foo (symlink to /dev/null), as Thunar runs it"
shot 01-before; gui '/usr/lib/qubes/qvm-actions.sh copy /home/user/foo' 12; shot 02-after-copy; dialogs; finish
say "move of foo"
gui '/usr/lib/qubes/qvm-actions.sh move /home/user/foo' 12; shot 03-after-move; dialogs; finish
r $SRC 'ls -l /home/user/foo'
say "the .kde name without kdialog"
gui '/usr/lib/qubes/qvm-copy-to-vm.kde /home/user/foo' 12; shot 04-after-kde; dialogs; finish
echo "[dom0: qrexec calls of qubes.Filecopy from $SRC since the start]"
journalctl --since "$T0" --no-pager -o cat | grep -E "qubes.Filecopy" | grep -F "$SRC" || echo "(none)"

say "normal use: copy of a regular file and of a name with a TAB (temporary policy)"
POL=/etc/qubes/policy.d/29-$P.policy
printf 'qubes.Filecopy * %s @default allow target=%s\nqubes.Filecopy +allow-all-names %s @default allow target=%s\n' $SRC $DST $SRC $DST > $POL
gui '/usr/lib/qubes/qvm-actions.sh copy /home/user/regular.txt' 15; shot 05-after-regular-copy; dialogs; finish
gui 'sh /home/user/copytab.sh' 15; dialogs; finish
rm -f $POL
r $DST "cd /home/user/QubesIncoming/$SRC 2>/dev/null && ls -b && sha256sum regular.txt" || echo "(nothing arrived)"
r $SRC 'sha256sum /home/user/regular.txt'
gone $SRC $DST
say "end $LABEL"
