#!/bin/bash
# run-t03.sh <scenario...>: live qui-devices scenarios (lane EXP-U14-VER-R2).
set -u
U=/home/user/exp-u14-r2; D=/root/completion-20261212/EXP-U14-VER-R2
drv() {
  echo "\$ t03.py $1    # as user in the XFCE session on :0"
  timeout 600 $D/u.sh python3 $U/t03.py $1 2>&1 | grep -v "Gtk-WARNING\|Gtk-CRITICAL\|GLib-GIO\|^$"
  echo "  (driver exit ${PIPESTATUS[0]})"
}
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q qubes-desktop-linux-manager python3-qubesadmin qubes-core-dom0
for q in e2e-u14-dvm1 e2e-u14-dvm2 e2e-u14-dvm3 e2e-u14-dvm4 e2e-u14-dvm5; do
  qvm-check -q $q 2>/dev/null && { qvm-prefs --default e2e-u14-a default_dispvm 2>/dev/null; qvm-kill $q 2>/dev/null; qvm-remove -f $q >/dev/null 2>&1; }
done
for SC in "$@"; do
  echo
  case $SC in
  new-dvm) echo "=== new-dvm: create a qube, then set template_for_dispvms (the steps of qubes-issues#10754)" ;;
  clone-dvm) echo "=== clone-dvm: clone the default disposable template" ;;
  settings-dvm) echo "=== settings-dvm: create a qube, then tick 'Disposable template' in its Qube Settings window (qubes-issues#10754 as written)" ;;
  issue-10754) echo "=== issue-10754: new disposable template, started once and shut down; a template removed" ;;
  refused-delete) echo "=== refused-delete: removing a disposable template that is still in use is refused" ;;
  internal-set) echo "=== internal-set: set and clear the 'internal' feature on a running qube" ;;
  internal-unset) echo "=== internal-unset: the qube is internal when the widget starts"
    qvm-features e2e-u14-back internal 1 ;;
  preload) echo "=== preload: a preloaded disposable is used; is it offered as an attach target?"
    echo "\$ qvm-features default-dvm preload-dispvm-max 1"; qvm-features default-dvm preload-dispvm-max 1
    P=""
    for i in $(seq 1 90); do
      P=$(qvm-features default-dvm preload-dispvm 2>/dev/null)
      if [ -n "$P" ]; then S=$(qvm-ls --raw-data --fields STATE $P 2>/dev/null); [ "$S" = Paused ] && break; fi
      sleep 4
    done
    echo "  preloaded disposable: ${P:-none} state=$(qvm-ls --raw-data --fields STATE $P 2>/dev/null) internal=$(qvm-features $P internal 2>/dev/null)" ;;
  eq) echo "=== eq: two devices with the same description"
    qvm-run -u root -p e2e-u14-back 'losetup /dev/loop5 /tmp/d1.img; losetup -a' < /dev/null | sed 's/^/  /'; sleep 8 ;;
  esac
  drv $SC 2>&1 | grep -v "DeprecationWarning\|widget_icon.set_visible\|asyncio.get_event_loop"
  case $SC in
  eq) qvm-run -u root -p e2e-u14-back 'losetup -d /dev/loop5' < /dev/null; sleep 5 ;;
  internal-unset) qvm-features --unset e2e-u14-back internal 2>/dev/null ;;
  preload) echo "\$ qvm-features --unset default-dvm preload-dispvm-max"; qvm-features --unset default-dvm preload-dispvm-max; sleep 10
    echo "  DispVM-class qubes left: $(qvm-ls --raw-data --fields NAME,CLASS,STATE | grep '|DispVM|' | tr '\n' ' ')" ;;
  esac
done
