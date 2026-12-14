#!/bin/bash
# run-t02.sh <tag> <scenario...>: live Qube Settings scenarios (lane EXP-U14-VER-R2).
set -u
TAG=$1; shift
U=/home/user/exp-u14-r2; D=/root/completion-20261212/EXP-U14-VER-R2
VM=e2e-u14-hvm; DEV=dom0:00_1f.3
drv() {
  echo "\$ t02.py $1 $TAG    # as user in the XFCE session on :0"
  timeout 300 $D/u.sh python3 $U/t02.py $1 $TAG 2>&1 | grep -v "^$\|QStandardPaths\|qt.qpa"
  echo "  (driver exit ${PIPESTATUS[0]})"
}
show() { echo "\$ asg.py show    # $1"; python3 $U/asg.py show; }
run() { echo "\$ $*"; "$@" 2>&1 | sed 's/^/  /'; }
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q qubes-manager python3-qubesadmin qubes-core-dom0
for SC in "$@"; do
  echo; python3 $U/asg.py clear >/dev/null
  case $SC in
  strict-off)
    echo "=== strict-off: PCI device assigned with no-strict-reset=True; untick it in Qube Settings"
    run qvm-device pci assign --required -o no-strict-reset=True $VM $DEV
    show "before the GUI run"; drv strict-off; show "after the GUI run" ;;
  strict-on)
    echo "=== strict-on: PCI device assigned with strict reset; tick no-strict-reset, Apply, untick, Apply"
    run qvm-device pci assign --required $VM $DEV
    show "before the GUI run"; drv strict-on; show "after the GUI run" ;;
  devices-normal)
    echo "=== devices-normal: add a PCI device and choose 'no strict reset' for it, Apply; then remove the device, Apply (normal use)"
    show "before the GUI run"; drv devices-normal; show "after the GUI run" ;;
  search)
    echo "=== search: type brackets into the device search box"
    drv search ;;
  prohibit)
    echo "=== prohibit: tick 'Prohibit start' and press OK (normal use)"
    qvm-features --unset $VM prohibit-start 2>/dev/null
    drv prohibit
    qvm-features --unset $VM prohibit-start 2>/dev/null ;;
  prohibit-empty)
    echo "=== prohibit-empty: tick 'Prohibit start', empty the rationale, tick again, change 'Allow fullscreen', OK"
    qvm-features --unset $VM prohibit-start 2>/dev/null; qvm-features --unset $VM gui-allow-fullscreen 2>/dev/null
    drv prohibit-empty
    run qvm-features $VM
    qvm-features --unset $VM prohibit-start 2>/dev/null; qvm-features --unset $VM gui-allow-fullscreen 2>/dev/null ;;
  esac
done
python3 $U/asg.py clear >/dev/null
