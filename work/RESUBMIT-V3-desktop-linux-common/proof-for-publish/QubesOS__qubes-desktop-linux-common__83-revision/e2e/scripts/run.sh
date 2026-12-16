#!/bin/bash
set -u
cd /root/e2e/RESUBMIT-V3-dlc83 || exit 1; source ./lib.sh
export SHOTS=0; START=$(date +%s)
log "=== $LANE: end-to-end run for QubesOS/qubes-desktop-linux-common#83 (tree $(awk '{print $3}' pkgs/v4/SOURCE_COMMIT))"
versions
(cd pkgs && for d in stock main v4; do echo "$d: $(cat $d/SOURCE_COMMIT 2>/dev/null)"; sha256sum $d/qubes-desktop-linux-common-[0-9]*.rpm $d/qubes-menus-*.rpm; done)
swaplog "SWAP START: qubes-desktop-linux-common + qubes-menus (main 992d022c, #83 revision e80f67c2, main again), qubesd restarts; throwaway qubes e2e-rv3dlc-red, e2e-rv3dlc-dvm, e2e-rv3dlc-dvm2 (+ their disposables), e2e-rv3dlc-nd, e2e-rv3dlc-tpl (clone of fedora-44-xfce); all removed at the end (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))"
cleanup(){
  log "--- cleanup (trap)"
  qvm-features --unset e2e-rv3dlc-dvm preload-dispvm-max 2>/dev/null; sleep 8
  for q in e2e-rv3dlc-nd e2e-rv3dlc-tpl $(qvm-features e2e-rv3dlc-dvm preload-dispvm 2>/dev/null) e2e-rv3dlc-dvm2 e2e-rv3dlc-dvm e2e-rv3dlc-red; do
    qvm-check -q $q 2>/dev/null && { qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q >/dev/null 2>&1; log "removed $q"; }
  done
  for q in $(qvm-ls --raw-data --fields NAME,TEMPLATE | awk -F'|' '$2 ~ /^e2e-rv3dlc-dvm2?$/ {print $1}'); do qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q >/dev/null 2>&1; log "removed leftover disposable $q"; done
  inst pkgs/stock
  if rpm -V qubes-desktop-linux-common qubes-menus; then V=clean; log "rpm -V qubes-desktop-linux-common qubes-menus: clean"; else V=DIFF; log "rpm -V qubes-desktop-linux-common qubes-menus: differences above"; fi
  versions
  log "qubesd tracebacks during the run: $(journalctl -u qubesd --since "@$START" --no-pager -o cat | grep -c Traceback)"
  log "left on the host: $(qvm-ls --raw-list | grep -c '^e2e-rv3dlc') e2e-rv3dlc qubes, $(ls -d $A/e2e-rv3dlc* 2>/dev/null | wc -l) appmenus dirs"
  rm -f /tmp/rv3dlc-*.out /tmp/rv3dlc-*.log
  swaplog "SWAP END restored: $(rpm -q qubes-desktop-linux-common qubes-menus | tr '\n' ' ')rpm-V=$V; throwaway qubes removed"
  log "RUN END"
}
trap cleanup EXIT
log "--- setup"
qvm-create -q --class AppVM --template fedora-44-xfce --label red e2e-rv3dlc-red
qvm-create -q --class AppVM --template fedora-44-xfce --label red e2e-rv3dlc-dvm
qvm-prefs e2e-rv3dlc-dvm template_for_dispvms True; qvm-features e2e-rv3dlc-dvm appmenus-dispvm 1
qvm-create -q --class AppVM --template fedora-44-xfce --label orange e2e-rv3dlc-dvm2
qvm-prefs e2e-rv3dlc-dvm2 template_for_dispvms True
sleep 6
qvm-features --unset e2e-rv3dlc-dvm2 menu-items; qvm-features e2e-rv3dlc-dvm2 default-menu-items "thunar.desktop xfce-settings-manager.desktop"
for q in e2e-rv3dlc-red e2e-rv3dlc-dvm e2e-rv3dlc-dvm2; do log "$q: class=$(qvm-prefs $q klass) template=$(qvm-prefs $q template) label=$(qvm-prefs $q label) template_for_dispvms=$(qvm-prefs $q template_for_dispvms) menu-items='$(qvm-features $q menu-items 2>/dev/null)' default-menu-items='$(qvm-features $q default-menu-items 2>/dev/null)'"; done
inst pkgs/main; log "##### ARM main ($(cat pkgs/main/SOURCE_COMMIT))"
bash scen-83b.sh main; bash time-83.sh main 4
inst pkgs/v4; log "##### ARM pr83 ($(cat pkgs/v4/SOURCE_COMMIT))"
bash scen-83b.sh pr83; bash time-83.sh pr83 4
inst pkgs/main; log "##### ARM reverted (main again, $(cat pkgs/main/SOURCE_COMMIT))"
bash scen-83b.sh reverted; bash time-83.sh reverted 4
