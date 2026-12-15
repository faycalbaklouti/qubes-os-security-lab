#!/bin/bash
# FW44: deleting the last firewall rule / clearing notes, stock 4.3.53 vs core-admin main d6f47cb4 vs main+fix.
# usage: flock /root/e2e/LOCK bash run.sh   (qubes e2e-fw44-a/-b/-d must exist)
set -u
D=/root/e2e/fw44; cd $D
STOCK=$D/pkgs/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
MAIN=$D/pkgs/qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
FIX=$D/pkgs/qubes-core-dom0-4.4.1-1.fw44fix.fc41.noarch.rpm
BK=$D/bk; PF=$D/bk.pass
log(){ echo "[$(date -u +%H:%M:%S)] $*"; }
run(){ echo "\$ $*"; "$@"; echo "[exit $?]"; }
api(){  # api <stdin-text|-> <method> <dest>: raw Admin API call, NULs shown as spaces
  if [ "$1" = "-" ]; then
    echo "\$ qubesd-query -e dom0 $2 $3"; out=$(qubesd-query -e dom0 "$2" "$3" | tr '\0' ' '; echo "[exit ${PIPESTATUS[0]}]")
  else
    echo "\$ printf '$1' | qubesd-query dom0 $2 $3"; out=$(printf "$1" | qubesd-query dom0 "$2" "$3" | tr '\0' ' '; echo "[exit ${PIPESTATUS[1]}]")
  fi
  echo "$out"
}
wait_qubesd(){ for i in $(seq 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; log "qubesd NOT answering"; return 1; }
dmcheck(){ local s; s=$(dmsetup info -c --noheadings -o name,attr 2>/dev/null | awk '$2 ~ /s/'); [ -n "$s" ] && log "WARNING suspended dm devices: $s"; true; }
install_core(){
  dmcheck
  log "installing $(basename $1)"
  rpm -Uvh --oldpackage --replacepkgs "$1" 2>&1 | grep -v "^\s*$" | tail -2
  systemctl restart qubesd; wait_qubesd; dmcheck
  log "now: $(rpm -q qubes-core-dom0); qubesd=$(systemctl is-active qubesd)"
}
versions(){
  log "uname -r: $(uname -r); xen: $(xl info | awk '/xen_version/{print $3}'); $(cat /etc/qubes-release); KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
  rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client | tr '\n' ' '; echo
  rpm -q --qf '[%{FILEDIGESTS} %{FILENAMES}\n]' qubes-core-dom0 | grep -E "qubes/api/__init__.py$|qubes/api/admin.py$"
  grep -A2 '"admin.vm.firewall.Set",\|"admin.vm.notes.Set",' /usr/lib/python3*/site-packages/qubes/api/admin.py | grep -E "Set|payload" | tr -s ' '
}
scenario(){
  Q=$1
  echo "--- 1. delete the only firewall rule (qusal qvm-wireguard does reset + del --rule-no 0)"
  run qvm-firewall $Q reset
  run qvm-firewall $Q list
  run qvm-firewall $Q del --rule-no 0
  run qvm-firewall --raw $Q list
  echo "--- 2. the same at the Admin API level: empty rule list"
  api - admin.vm.firewall.Set $Q
  echo "--- 3. regression: deleting a rule that is not the last one"
  run qvm-firewall $Q reset
  run qvm-firewall $Q add drop
  run qvm-firewall $Q del --rule-no 0
  run qvm-firewall --raw $Q list
  echo "--- 4. regression: invalid rules are still rejected"
  api 'action=accept\nbogus\n' admin.vm.firewall.Set $Q
  run qvm-firewall --raw $Q list
  echo "--- 5. same root cause: clearing qube notes"
  run qvm-notes --set 'hello' $Q
  run qvm-notes --force --delete $Q
  run qvm-notes --print $Q
}
clone_restore(){
  echo "--- 6. qvm-clone of e2e-fw44-a, whose rule list is empty (set on 4.3)"
  run qvm-firewall --raw e2e-fw44-a list
  run qvm-clone e2e-fw44-a e2e-fw44-c
  run qvm-check e2e-fw44-c
  qvm-check -q e2e-fw44-c 2>/dev/null && run qvm-firewall --raw e2e-fw44-c list
  qvm-check -q e2e-fw44-c 2>/dev/null && run qvm-remove -f e2e-fw44-c
  echo "--- 7. restore the 4.3 backup of e2e-fw44-a (empty rule list) under a new name"
  echo "\$ echo y | qvm-backup-restore -p $PF --rename-conflicting $(ls $BK/qubes-*)"; echo y | qvm-backup-restore -p $PF --rename-conflicting $(ls $BK/qubes-*); echo "[exit $?]"
  R=$(qvm-ls --raw-list | grep -x 'e2e-fw44-a[0-9]*' | grep -vx e2e-fw44-a | head -1)
  echo "restored as: ${R:-<none>}"
  if [ -n "$R" ]; then run qvm-firewall --raw $R list; run qvm-remove -f $R; fi
}

echo "$(date -u +%FT%TZ) FW44 START swap qubes-core-dom0 -> 4.4.1-1.l1d6f47cb4 (core-admin main d6f47cb4) and 4.4.1-1.fw44fix, restore 4.3.53 after" >> /root/e2e/SWAP.log
trap 'log "--- restore (trap)"; install_core $STOCK; if rpm -V qubes-core-dom0 | grep -v "/var/run/qubes$"; then log "rpm -V: DIFFERENCES above"; else log "rpm -V qubes-core-dom0: clean (only the pre-existing /var/run/qubes mode note)"; fi; versions; echo "$(date -u +%FT%TZ) FW44 END restored $(rpm -q qubes-core-dom0)" >> /root/e2e/SWAP.log' EXIT

log "##### ARM before: stock qubes-core-dom0 4.3.53"
install_core $STOCK
versions
S=$(date -u '+%F %T')
scenario e2e-fw44-a
echo "--- setup: leave e2e-fw44-a with an empty rule list and back it up (4.3 format)"
run qvm-firewall e2e-fw44-a reset
run qvm-firewall e2e-fw44-a del --rule-no 0
run qvm-firewall --raw e2e-fw44-a list
rm -rf $BK; mkdir -p $BK; echo fw44-test-passphrase > $PF
run qvm-backup -y -p $PF $BK e2e-fw44-a
ls -la $BK
journalctl -u qubesd --since "$S" --no-pager -o short-iso | grep -E "failed call" | tail -5

log "##### ARM after: core-admin main d6f47cb4"
install_core $MAIN
versions
S=$(date -u '+%F %T')
scenario e2e-fw44-b
clone_restore
echo "--- qubesd journal"
journalctl -u qubesd --since "$S" --no-pager -o short-iso | grep -E "failed call" | tail -12

log "##### ARM fix: core-admin main d6f47cb4 + wants_payload=None for firewall.Set and notes.Set"
install_core $FIX
versions
S=$(date -u '+%F %T')
scenario e2e-fw44-d
clone_restore
echo "--- qubesd journal"
journalctl -u qubesd --since "$S" --no-pager -o short-iso | grep -E "failed call" | tail -12
log "##### done"
