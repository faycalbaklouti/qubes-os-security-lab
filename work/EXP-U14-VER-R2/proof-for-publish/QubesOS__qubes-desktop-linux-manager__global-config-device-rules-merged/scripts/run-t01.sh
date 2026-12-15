#!/bin/bash
# run-t01.sh <tag>: live Global Config device-assignment scenarios (lane EXP-U14-ver).
# Each scenario is set up with qvm-device, then the installed Global Config code runs
# in the user's session (t01.py), then the result is read back from qubesd.
set -u
TAG=$1; shift
U=/home/user/exp-u14-ver; D=/root/completion-20261212/EXP-U14-ver
B=e2e-u14-back; B2=e2e-u14-back2
drv() {
  echo "\$ t01.py $1 $TAG    # as user in the XFCE session on :0"
  timeout 420 $D/u.sh python3 $U/t01.py $1 $TAG 2>&1 | grep -v "Gtk-WARNING\|Gtk-CRITICAL\|GLib-GObject\|^$"
  echo "  (driver exit ${PIPESTATUS[0]})"
}
show() { echo "\$ asg.py show    # $1"; python3 $U/asg.py show; }
run() { echo "\$ $*"; "$@" 2>&1 | sed 's/^/  /'; }
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q qubes-desktop-linux-manager python3-qubesadmin qubes-core-dom0
echo "block devices: $(qvm-device block list | tr -s ' ' | cut -d' ' -f1 | tr '\n' ' ')"
for SC in "$@"; do
  echo; python3 $U/asg.py clear >/dev/null
  case $SC in
  mode)
    echo "=== mode: one device, auto-attach for one qube and ask-to-attach for another"
    run qvm-device block assign e2e-u14-a $B:loop0
    run qvm-device block assign --ask e2e-u14-b $B:loop0
    show "before the GUI run"; drv mode; show "after the GUI run" ;;
  ro-gui)
    echo "=== ro-gui: read-only rule created in the GUI, then read-only unticked in the GUI"
    drv ro-gui; show "after the GUI run" ;;
  ro-cli)
    echo "=== ro-cli: read-only rule created with qvm-device --ro, then edited in the GUI"
    run qvm-device block assign --ro e2e-u14-b $B:loop2
    show "before the GUI run"; drv ro-cli; show "after the GUI run" ;;
  invalid)
    echo "=== invalid: a rule with an option the GUI does not handle, and a rule for dom0"
    run qvm-device block assign -o frontend-dev=xvdq e2e-u14-c $B:loop2
    run qvm-device block assign dom0 $B:loop1
    show "before the GUI run"; drv invalid; show "after the GUI run" ;;
  dupid)
    echo "=== dupid: two backends expose loop0 with the same device id"
    run qvm-run -u root -p $B2 'losetup /dev/loop0 /tmp/x1.img; losetup -a'
    sleep 8; echo "block devices: $(qvm-device block list | tr -s ' ' | cut -d' ' -f1 | tr '\n' ' ')"
    run qvm-device block assign e2e-u14-a $B:loop0
    run qvm-device block assign e2e-u14-b $B2:loop0
    show "before the GUI run"; drv dupid; show "after the GUI run"
    run qvm-run -u root -p $B2 'losetup -d /dev/loop0; losetup -a'; sleep 6 ;;
  backend)
    echo "=== backend: same port and device id in two backend qubes, one rule each"
    run qvm-run -u root -p $B2 'losetup /dev/loop0 /tmp/x1.img; losetup -a'
    sleep 8; echo "block devices: $(qvm-device block list | tr -s ' ' | cut -d' ' -f1 | tr '\n' ' ')"
    run qvm-device block assign e2e-u14-a $B2:loop0
    run qvm-device block assign e2e-u14-b $B:loop0
    show "before the GUI run"; drv backend; show "after the GUI run"
    run qvm-run -u root -p $B2 'losetup -d /dev/loop0; losetup -a'; sleep 6 ;;
  readd)
    echo "=== readd: remove a rule and add it again for the same device and qube, then save"
    run qvm-device block assign e2e-u14-a $B:loop1
    show "before the GUI run"; drv readd; show "after the GUI run" ;;
  normal)
    echo "=== normal: add, edit and remove a rule (regression check)"
    drv normal; show "after the GUI run" ;;
  esac
done
python3 $U/asg.py clear >/dev/null
