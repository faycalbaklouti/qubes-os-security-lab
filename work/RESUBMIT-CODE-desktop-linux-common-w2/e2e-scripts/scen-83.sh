#!/bin/bash
cd /root/e2e/RESUBMIT-CODE-dlc-w2 || exit 1; source ./lib.sh; ARM=$1; N=$2; DVM=e2e-rdw2-dvm
log "[$ARM] $DVM: template_for_dispvms=$(qvm-prefs $DVM template_for_dispvms) template=$(qvm-prefs $DVM template) guivm=$(qvm-prefs $DVM guivm) netvm='$(qvm-prefs $DVM netvm)'; menu-items='$(qvm-features $DVM menu-items)'"
log "[$ARM] warm-up disposable (not counted): $(qvm-run -p --dispvm=$DVM -- hostname 2>&1)"; sleep 3
for i in $(seq 1 $N); do
  S0=$(date +%s); sleep 1
  t0=$(date +%s.%N); h=$(qvm-run -p --dispvm=$DVM -- hostname 2>&1); rc=$?; t1=$(date +%s.%N)
  sleep 4
  log "[$ARM] unnamed run $i: qvm-run -p --dispvm=$DVM -- hostname rc=$rc in $(awk "BEGIN{printf \"%.2f\", $t1-$t0}") s (start, run, shutdown); disposable $h: $(counts $S0 "$h")"
  sleep 2
done
S0=$(date +%s); sleep 1; P=
qvm-features $DVM preload-dispvm-max 1
for i in $(seq 120); do P=$(qvm-features $DVM preload-dispvm 2>/dev/null | awk '{print $1}'); [ -n "$P" ] && qvm-check -q --running $P 2>/dev/null && break; sleep 1; done
sleep 5
h=$(qvm-run -p --dispvm=$DVM -- hostname 2>&1); rc=$?
sleep 5; qvm-features --unset $DVM preload-dispvm-max
for i in $(seq 60); do qvm-check -q $P 2>/dev/null || break; sleep 1; done; sleep 5
log "[$ARM] preloaded disposable $P (preload-dispvm-max=1, used by qvm-run -p --dispvm=$DVM: ran in '$h' rc=$rc; then preload-dispvm-max unset): $(counts $S0 "$P"); exists now: $(qvm-check $P 2>&1)"
log "[$ARM] preload-dispvm left on $DVM: '$(qvm-features $DVM preload-dispvm 2>/dev/null)'"
S0=$(date +%s); sleep 1; ND=e2e-rdw2-nd
qvm-create -q --class DispVM --template $DVM --label red $ND && qvm-start -q $ND && qvm-shutdown -q --wait $ND && qvm-remove -f $ND >/dev/null; sleep 3
log "[$ARM] named disposable $ND (create, start, stop, remove): $(counts $S0 $ND); exists now: $(qvm-check $ND 2>&1)"
S0=$(date +%s); sleep 1
qvm-prefs e2e-rdw2-red label orange; sleep 4
log "[$ARM] AppVM e2e-rdw2-red label red -> orange: $(counts $S0 e2e-rdw2-red)"
qvm-prefs e2e-rdw2-red label red; sleep 4
log "[$ARM] menu files of the disposable template $DVM in the dom0 menu: $(grep -l "$DVM" /home/user/.local/share/applications/*.desktop 2>/dev/null | wc -l)"
