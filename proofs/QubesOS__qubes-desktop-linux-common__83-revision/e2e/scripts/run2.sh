#!/bin/bash
set -u
cd /root/e2e/RESUBMIT-CODE-dlc-w2 || exit 1; source ./lib.sh
mkdir -p shots; START=$(date +%s)
log "=== $LANE run 2 for QubesOS/qubes-desktop-linux-common#83 (regression checks and startup timing) and #84 (final tree); lock held by pid $"
versions
(cd pkgs && for d in main pr83 pr84; do echo "$d: $(cat $d/SOURCE_COMMIT)"; sha256sum $d/qubes-desktop-linux-common-[0-9]*.rpm $d/qubes-menus-*.rpm; done)
swaplog "SWAP START: run 2, qubes-desktop-linux-common + qubes-menus (main 992d022c, #83 revision a4080c64, main, #84 revision 589edd0c, main, #83 revision), qubesd restarts; throwaway qubes e2e-rdw2-blue, e2e-rdw2-red, e2e-rdw2-dvm, e2e-rdw2-dvm2 (+ their disposables), e2e-rdw2-nd, e2e-rdw2-tpl (clone of fedora-44-xfce); all removed at the end (boot_id $(cat /proc/sys/kernel/random/boot_id))"
cleanup(){
  log "--- cleanup (trap)"
  qvm-features --unset e2e-rdw2-dvm preload-dispvm-max 2>/dev/null; sleep 8
  for q in e2e-rdw2-nd e2e-rdw2-tpl $(qvm-features e2e-rdw2-dvm preload-dispvm 2>/dev/null) e2e-rdw2-dvm2 e2e-rdw2-dvm e2e-rdw2-red e2e-rdw2-blue; do
    qvm-check -q $q 2>/dev/null && { qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q >/dev/null 2>&1; log "removed $q"; }
  done
  for q in $(qvm-ls --raw-data --fields NAME,TEMPLATE | awk -F'|' '$2 ~ /^e2e-rdw2-dvm2?$/ {print $1}'); do qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q >/dev/null 2>&1; log "removed leftover disposable $q"; done
  inst pkgs/stock
  if rpm -V qubes-desktop-linux-common qubes-menus; then V=clean; log "rpm -V qubes-desktop-linux-common qubes-menus: clean"; else V=DIFF; log "rpm -V qubes-desktop-linux-common qubes-menus: differences above"; fi
  versions
  log "qubesd tracebacks during run 2: $(journalctl -u qubesd --since "@$START" --no-pager -o cat | grep -c Traceback)"
  log "left on the host: $(qvm-ls --raw-list | grep -c '^e2e-rdw2') e2e-rdw2 qubes, $(ls -d $A/e2e-rdw2* 2>/dev/null | wc -l) appmenus dirs"
  rm -f /tmp/rdw2-*.out /tmp/rdw2-*.log
  swaplog "SWAP END restored: $(rpm -q qubes-desktop-linux-common qubes-menus | tr '\n' ' ')rpm-V=$V; throwaway qubes removed"
  log "RUN END"
}
trap cleanup EXIT
log "--- setup"
qvm-create -q --class AppVM --template fedora-44-xfce --label blue e2e-rdw2-blue
qvm-create -q --class AppVM --template fedora-44-xfce --label red e2e-rdw2-red
qvm-create -q --class AppVM --template fedora-44-xfce --label red e2e-rdw2-dvm
qvm-prefs e2e-rdw2-dvm template_for_dispvms True; qvm-features e2e-rdw2-dvm appmenus-dispvm 1
qvm-create -q --class AppVM --template fedora-44-xfce --label orange e2e-rdw2-dvm2
qvm-prefs e2e-rdw2-dvm2 template_for_dispvms True
sleep 6
qvm-features --unset e2e-rdw2-dvm2 menu-items; qvm-features e2e-rdw2-dvm2 default-menu-items "thunar.desktop xfce-settings-manager.desktop"
for q in e2e-rdw2-blue e2e-rdw2-red e2e-rdw2-dvm e2e-rdw2-dvm2; do log "$q: class=$(qvm-prefs $q klass) template=$(qvm-prefs $q template) label=$(qvm-prefs $q label) template_for_dispvms=$(qvm-prefs $q template_for_dispvms) netvm='$(qvm-prefs $q netvm)' menu-items='$(qvm-features $q menu-items 2>/dev/null)' default-menu-items='$(qvm-features $q default-menu-items 2>/dev/null)'"; done
log "qubes-app-menu running in the session before the run: $(pgrep -u user -f qubes-app-menu >/dev/null && echo yes || echo no)"
inst pkgs/main; log "##### ARM main ($(cat pkgs/main/SOURCE_COMMIT))"
bash scen-83b.sh main; bash time-83.sh main 4; bash scen-84.sh main
inst pkgs/pr83; log "##### ARM pr83 ($(cat pkgs/pr83/SOURCE_COMMIT))"
bash scen-83b.sh pr83; bash time-83.sh pr83 4
inst pkgs/main; log "##### ARM reverted (main again, $(cat pkgs/main/SOURCE_COMMIT))"
bash scen-83b.sh reverted; bash time-83.sh reverted 4
inst pkgs/pr84; log "##### ARM pr84 ($(cat pkgs/pr84/SOURCE_COMMIT))"
bash scen-84.sh pr84
inst pkgs/main; log "##### ARM reverted84 (main again, $(cat pkgs/main/SOURCE_COMMIT))"
bash scen-84.sh reverted84
inst pkgs/pr83; log "##### ARM pr83-again ($(cat pkgs/pr83/SOURCE_COMMIT))"
SHOTS=0 bash time-83.sh pr83-again 4
