#!/bin/bash
set -u
cd /root/e2e/RV3DLC84 || exit 1; source ./lib.sh
mkdir -p shots; START=$(date +%s)
log "=== $LANE end-to-end run for QubesOS/qubes-desktop-linux-common#84 (revision tree 6a89d029); lock held"
versions
(cd pkgs && for d in main rv84; do echo "$d: $(cat $d/SOURCE_COMMIT)"; sha256sum $d/*.rpm; done; sha256sum stock/*.rpm)
swaplog "SWAP START: qubes-desktop-linux-common + qubes-menus (main 992d022c, #84 revision a0447901, main again), qubesd restarts; throwaway qubes e2e-rv3dlc84-blue, e2e-rv3dlc84-red, removed at the end"
cleanup(){
  log "--- cleanup (trap)"
  for q in e2e-rv3dlc84-red e2e-rv3dlc84-blue; do qvm-check -q $q 2>/dev/null && { qvm-remove -f $q >/dev/null 2>&1; log "removed $q"; }; done
  inst pkgs/stock
  if rpm -V qubes-desktop-linux-common qubes-menus; then R=clean; else R=DIFF; fi
  log "rpm -V qubes-desktop-linux-common qubes-menus: $R"
  versions
  log "qubesd tracebacks during the run: $(journalctl -u qubesd --since "@$START" --no-pager -o cat | grep -c Traceback)"
  log "left on the host: $(qvm-ls --raw-list | grep -c '^e2e-rv3dlc84') e2e-rv3dlc84 qubes, $(ls -d $A/e2e-rv3dlc84* 2>/dev/null | wc -l) appmenus dirs"
  swaplog "SWAP END restored: $(rpm -q qubes-desktop-linux-common qubes-menus | tr '\n' ' ')rpm-V=$R; throwaway qubes removed (KSM run=$(cat /sys/kernel/mm/ksm/run))"
  log "RUN END"
}
trap cleanup EXIT
qvm-create -q --class AppVM --template fedora-44-xfce --label blue e2e-rv3dlc84-blue
qvm-create -q --class AppVM --template fedora-44-xfce --label red e2e-rv3dlc84-red
sleep 5
inst pkgs/main; log "##### ARM main ($(cat pkgs/main/SOURCE_COMMIT))"; bash scen.sh main
inst pkgs/rv84; log "##### ARM revision ($(cat pkgs/rv84/SOURCE_COMMIT))"; bash scen.sh revision
inst pkgs/main; log "##### ARM main-again ($(cat pkgs/main/SOURCE_COMMIT))"; SHOTS=0 bash scen.sh main-again
