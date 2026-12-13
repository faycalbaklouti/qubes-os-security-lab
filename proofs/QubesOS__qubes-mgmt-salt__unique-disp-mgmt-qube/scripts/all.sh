#!/bin/bash
# all.sh: every arm in order; each step writes logs/<step>-<arm>.log
. /root/completion-20261212/EXP-U17-REV2/lib.sh
RPMS=$L/rpms
step() {
  local name=$1; shift
  echo "$(date -u +%FT%TZ) start $name $*"
  bash $L/$name.sh "$@" > $L/logs/$name-$1.log 2>&1
  echo "$(date -u +%FT%TZ) done  $name $1: $(grep -h -E 'TEST_RESULT|SCRIPT_DONE' $L/logs/$name-$1.log | tr '\n' ' ')"
}
step arm stock stock
step arm main $RPMS/qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2main.fc41.noarch.rpm
step parallel main
step startfail main
step arm fix $RPMS/qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2fix.fc41.noarch.rpm
step parallel fix
step startfail fix
step reqrefused fix
step prestart fix
step mustkeep fix
step arm revert $RPMS/qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2revert.fc41.noarch.rpm
step parallel revert
step startfail revert
echo ALL_DONE
