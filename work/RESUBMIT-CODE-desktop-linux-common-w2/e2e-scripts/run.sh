#!/bin/bash
set -u
cd /root/e2e/RESUBMIT-CODE-dlc-w2 || exit 1; source ./lib.sh
mkdir -p shots; START=$(date +%s)
log "=== $LANE end-to-end run for QubesOS/qubes-desktop-linux-common#83 and #84; lock held by pid $$"
versions
log "stock packages for the restore: $(rpm -K pkgs/stock/*.rpm | tr '\n' ' ')"
(cd pkgs && for d in stock main pr84 pr83; do echo "$d: $(cat $d/SOURCE_COMMIT 2>/dev/null || echo 'signed 4.3.1 from yum.qubes-os.org r4.3 current')"; sha256sum $d/qubes-desktop-linux-common-[0-9]*.rpm $d/qubes-menus-*.rpm; done)
swaplog "SWAP START: qubes-desktop-linux-common + qubes-menus (stock 4.3.1, main 992d022c, PR revisions, main again), qubesd restarts; throwaway qubes e2e-rdw2-blue, e2e-rdw2-red, e2e-rdw2-dvm (+ its disposables), e2e-rdw2-nd; all removed at the end (boot_id $(cat /proc/sys/kernel/random/boot_id))"
cleanup(){
  log "--- cleanup (trap)"
  qvm-features --unset e2e-rdw2-dvm preload-dispvm-max 2>/dev/null; sleep 5
  for q in e2e-rdw2-nd $(qvm-features e2e-rdw2-dvm preload-dispvm 2>/dev/null) e2e-rdw2-dvm e2e-rdw2-red e2e-rdw2-blue; do
    qvm-check -q $q 2>/dev/null && { qvm-kill $q >/dev/null 2>&1; qvm-remove -f $q >/dev/null 2>&1; log "removed $q"; }
  done
  inst pkgs/stock
  if rpm -V qubes-desktop-linux-common qubes-menus; then V=clean; log "rpm -V qubes-desktop-linux-common qubes-menus: clean"; else V=DIFF; log "rpm -V qubes-desktop-linux-common qubes-menus: differences above"; fi
  versions
  log "qubesd tracebacks during the run: $(journalctl -u qubesd --since "@$START" --no-pager -o cat | grep -c Traceback)"
  log "left on the host: $(qvm-ls --raw-list | grep -c '^e2e-rdw2') e2e-rdw2 qubes, $(ls -d $A/e2e-rdw2* 2>/dev/null | wc -l) appmenus dirs"
  swaplog "SWAP END restored: $(rpm -q qubes-desktop-linux-common qubes-menus | tr '\n' ' ')rpm-V=$V; throwaway qubes removed"
  log "RUN END"
}
trap cleanup EXIT
log "--- setup"
qvm-create -q --class AppVM --template fedora-44-xfce --label blue e2e-rdw2-blue
qvm-create -q --class AppVM --template fedora-44-xfce --label red e2e-rdw2-red
qvm-create -q --class AppVM --template fedora-44-xfce --label red e2e-rdw2-dvm
qvm-prefs e2e-rdw2-dvm template_for_dispvms True; qvm-features e2e-rdw2-dvm appmenus-dispvm 1
sleep 5
for q in e2e-rdw2-blue e2e-rdw2-red e2e-rdw2-dvm; do log "$q: class=$(qvm-prefs $q klass) template=$(qvm-prefs $q template) label=$(qvm-prefs $q label) netvm='$(qvm-prefs $q netvm)' memory=$(qvm-prefs $q memory) maxmem=$(qvm-prefs $q maxmem) menu-items='$(qvm-features $q menu-items)'"; done
log "##### ARM stock (signed packages as installed)"; digests
bash scen-84.sh stock; bash scen-83.sh stock 2
inst pkgs/main; log "##### ARM main ($(cat pkgs/main/SOURCE_COMMIT))"
bash scen-84.sh main; bash scen-83.sh main 8
inst pkgs/pr84; log "##### ARM pr84 ($(cat pkgs/pr84/SOURCE_COMMIT))"
bash scen-84.sh pr84
inst pkgs/pr83; log "##### ARM pr83 ($(cat pkgs/pr83/SOURCE_COMMIT))"
bash scen-83.sh pr83 8
inst pkgs/main; log "##### ARM reverted (main again, $(cat pkgs/main/SOURCE_COMMIT))"
bash scen-84.sh reverted; bash scen-83.sh reverted 8
