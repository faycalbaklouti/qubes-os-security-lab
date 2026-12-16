#!/bin/bash
# QubesOS/qubes-core-agent-linux#716 (single checker run, tree c200bd7f) in a bare-metal Qubes OS 4.3.2 dom0 with its
# real display :0. Runs what Thunar's "Copy to other qube" and "Move to other qube" run (qvm-actions.sh) in a source
# qube on the template under test and takes whole-screen screenshots of dom0's root window. Adds to g716.sh: a copy
# while every program prints a loader warning on stderr, and a count of temporary files left in the source qube.
# g716c.sh adds a copy and a move of the symlink with stderr closed.
# Run under flock /root/e2e/LOCK.display. usage: g716c.sh <label> <source-template>
set -u
. /root/e2e/RV3CAL2/lib.sh
LABEL=$1 ST=$2
SRC=$P-src DST=$P-dst
S=/var/tmp/$P-shots; mkdir -p $S; chmod 777 $S
shot() { runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority timeout 10 gm import -window root "$S/$LABEL-$1.png" && echo "screenshot $S/$LABEL-$1.png"; }
gui() { qvm-run -q "$SRC" "bash -c '$1; echo rc=\$? > /tmp/rc'" & sleep "${2:-10}"; }
dialogs() { r $SRC 'pgrep -a zenity || echo "(no zenity)"; pgrep -a kdialog || true'; }
finish() { r $SRC 'pkill zenity; pkill kdialog; true'; wait; echo "$(r $SRC 'cat /tmp/rc 2>/dev/null; rm -f /tmp/rc')"; }
tmpfiles() { echo "temporary files in the source qube's /tmp: $(r $SRC 'find /tmp -maxdepth 1 -name "tmp.*" | wc -l')"; }
gone $SRC $DST
say "run $LABEL: source template $ST (dom0 boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))"
rpm -q qubes-core-dom0 qubes-gui-daemon
qvm-create -q -C AppVM -t "$ST" -l red --prop netvm= $SRC
qvm-create -q -C AppVM -t fedora-44-xfce -l blue --prop netvm= $DST
start $SRC; start $DST
r $SRC 'rpm -q qubes-core-agent zenity; sha256sum /usr/lib/qubes/qvm-copy-to-vm.gnome; rpm -q kdialog 2>&1 | tail -1'
qvm-run -q -p -u user $SRC 'cd; ln -sf /dev/null foo; echo hello > regular.txt; echo warned > warn.txt; printf data > "$(printf "tab\tname.txt")"; ls -l foo
printf "%s\n" "exec /usr/lib/qubes/qvm-actions.sh copy \"/home/user/\$(printf \"tab\\\\tname.txt\")\"" > copytab.sh; cat copytab.sh'
tmpfiles
T0=$(date '+%F %T')

say "copy of foo (symlink to /dev/null), as Thunar runs it"
shot 01-before; gui '/usr/lib/qubes/qvm-actions.sh copy /home/user/foo' 12; shot 02-after-copy; dialogs; finish
say "move of foo"
gui '/usr/lib/qubes/qvm-actions.sh move /home/user/foo' 12; shot 03-after-move; dialogs; finish
r $SRC 'ls -l /home/user/foo'
say "the .kde name without kdialog"
gui '/usr/lib/qubes/qvm-copy-to-vm.kde /home/user/foo' 12; shot 04-after-kde; dialogs; finish
say "copy and move of foo with stderr closed"
gui '/usr/lib/qubes/qvm-actions.sh copy /home/user/foo 2>&-' 12; shot 04b-after-copy-stderr-closed; dialogs; finish
gui '/usr/lib/qubes/qvm-actions.sh move /home/user/foo 2>&-' 12; dialogs; finish
r $SRC 'ls -l /home/user/foo'
echo "[dom0: qrexec calls of qubes.Filecopy from $SRC since the start]"
journalctl --since "$T0" --no-pager -o cat | grep -E "qubes.Filecopy" | grep -F "$SRC" || echo "(none)"
tmpfiles

say "normal use: copy of a regular file, of a name with a TAB, and of a file while a loader warning goes to stderr (temporary policy)"
POL=/etc/qubes/policy.d/29-$P.policy
printf 'qubes.Filecopy * %s @default allow target=%s\nqubes.Filecopy +allow-all-names %s @default allow target=%s\n' $SRC $DST $SRC $DST > $D/policy.new
qubes-policy-lint $D/policy.new || { echo "POLICY_LINT_FAILED"; gone $SRC $DST; exit 1; }
mv $D/policy.new $POL
gui '/usr/lib/qubes/qvm-actions.sh copy /home/user/regular.txt' 15; shot 05-after-regular-copy; dialogs; finish
gui 'sh /home/user/copytab.sh' 15; dialogs; finish
gui 'LD_PRELOAD=/nonexistent-lib.so /usr/lib/qubes/qvm-actions.sh copy /home/user/warn.txt 2>/tmp/warn.err' 15; dialogs; finish
r $SRC 'echo "[stderr of the copy with the loader warning]"; cat /tmp/warn.err; rm -f /tmp/warn.err'
rm -f $POL
r $DST "cd /home/user/QubesIncoming/$SRC 2>/dev/null && ls -b && sha256sum regular.txt warn.txt" || echo "(nothing arrived)"
r $SRC 'sha256sum /home/user/regular.txt /home/user/warn.txt'
tmpfiles
gone $SRC $DST
say "end $LABEL"
