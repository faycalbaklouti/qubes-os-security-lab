#!/bin/bash
. "$(dirname "$0")/lib.sh"
echo "=== RESTORE: qvm-backup-restore --paranoid-mode of the backup that holds $RESTORED ==="
hdr
run_cmd "loginctl list-sessions --no-legend | grep seat0"
run_cmd "qvm-start --skip-if-running $STORE"
run_cmd "qvm-run -p $STORE 'ls -l /home/user/untrusted-backup.qubes' < /dev/null"
echo "--- lab setting: the global management_dispvm is unset on this host; it points to $RDVM for this command only"
reset_pref() {
  qubes-prefs --default management_dispvm
  echo "$(date -u +%FT%TZ) $LANE restore: global management_dispvm reset to its default ($(qubes-prefs | grep '^management_dispvm ' | tr -s ' '))" >> /root/pr50-test-swap.log
}
trap reset_pref EXIT
run_cmd "qubes-prefs | grep -E '^(management_dispvm|default_dispvm) '"
echo "$(date -u +%FT%TZ) $LANE restore: global management_dispvm set to $RDVM for one paranoid-mode restore" >> /root/pr50-test-swap.log
run_cmd "qubes-prefs management_dispvm $RDVM; qubes-prefs | grep '^management_dispvm '"
run_cmd "qvm-backup-restore --paranoid-mode --auto-close -d $STORE -p $L/bkpass /home/user/untrusted-backup.qubes < /dev/null"
trap - EXIT
reset_pref
run_cmd "qubes-prefs | grep -E '^(management_dispvm|default_dispvm) '"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM $RESTORED; qvm-features $RESTORED; qvm-tags $RESTORED"
run_cmd "qvm-shutdown --wait $STORE"
run_cmd "qvm-ls --raw-list | grep -x disp-backup-restore"
echo SCRIPT_DONE restore
