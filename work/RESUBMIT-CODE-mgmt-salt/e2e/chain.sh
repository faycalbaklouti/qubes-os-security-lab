#!/bin/bash
. "$(dirname "$(readlink -f "$0")")/lib.sh"
C=$1
stop() { echo "$(date -u +%FT%TZ) CHAIN_STOP $C: $*"; exit 1; }
case $C in
  first)
    bash $L/phase.sh setup
    for q in $MGMT $TARGET $PLAIN $OTHER $SP1 $SP2 $STORE $TPL_FEDORA $TPL_DEBIAN; do
      qvm-check -q $q 2>/dev/null || stop "setup left no qube $q"
    done
    qvm-check -q $RESTORED 2>/dev/null && stop "setup did not remove $RESTORED"
    bash $L/prep-restore.sh > $L/logs/prep-restore.log 2>&1
    grep -h SCRIPT_DONE $L/logs/prep-restore.log
    qvm-check -q $RDVM 2>/dev/null || stop "no qube $RDVM"
    grep -q '^/usr/bin/qvm-backup-restore' $L/logs/prep-restore.log || stop "the restore tool is not in $RTPL"
    bash $L/phase.sh restore
    qvm-check -q $RESTORED 2>/dev/null || stop "the restore created no qube $RESTORED"
    bash $L/phase.sh main
    bash $L/phase.sh main2
    bash $L/phase.sh nomem ;;
  final)
    qvm-check -q $RESTORED 2>/dev/null && stop "$RESTORED exists before the restore"
    bash $L/phase.sh restore
    qvm-check -q $RESTORED 2>/dev/null || stop "the restore created no qube $RESTORED"
    bash $L/phase.sh stock
    bash $L/phase.sh main1
    bash $L/phase.sh mainx
    bash $L/phase.sh fix
    bash $L/phase.sh revert
    bash $L/phase.sh removed ;;
esac
echo "$(date -u +%FT%TZ) CHAIN_DONE $C"
