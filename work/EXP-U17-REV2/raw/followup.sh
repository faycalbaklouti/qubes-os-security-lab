#!/bin/bash
# followup.sh: main arm again from the post-restore state, the never-started cleanup on main, per-run log files
. /root/completion-20261212/EXP-U17-REV2/lib.sh
RPMS=$L/rpms
step() {
  local name=$1; shift
  echo "$(date -u +%FT%TZ) start $name $*"
  bash $L/$name.sh "$@" > $L/logs/$name-$1.log 2>&1
  echo "$(date -u +%FT%TZ) done  $name $1: $(grep -h -E 'TEST_RESULT|SCRIPT_DONE' $L/logs/$name-$1.log | tr '\n' ' ')"
}
step arm main-rerun $RPMS/qubes-mgmt-salt-admin-tools-4.2.4-2.u17r2main.fc41.noarch.rpm
step prestart main
{
  echo "=== LEFTOVERS AND LOG FILES after all runs ==="
  hdr
  rpm -q qubes-mgmt-salt-admin-tools
  run_cmd "qvm-ls --raw-list | grep '^disp-mgmt-'"
  run_cmd "ls /var/log/qubes /var/log/xen/console /var/log/libvirt/libxl | grep -E 'disp-mgmt-e2e-u17r2-(vi|pl|sh)' | sort"
  echo "distinct management DispVM names with dom0 log files:"
  ls /var/log/qubes /var/log/xen/console /var/log/libvirt/libxl | grep -oE 'disp-mgmt-e2e-u17r2-[a-z]{2}-[0-9a-f]{8}' | sort -u | wc -l
  run_cmd "qvm-check -q disp-mgmt-e2e-u17r2-plain && qvm-remove --force disp-mgmt-e2e-u17r2-plain; qvm-ls --raw-list | grep '^disp-mgmt-'"
  echo SCRIPT_DONE leftovers
} > $L/logs/leftovers.log 2>&1
echo "$(date -u +%FT%TZ) done  leftovers"
echo FOLLOWUP_DONE
