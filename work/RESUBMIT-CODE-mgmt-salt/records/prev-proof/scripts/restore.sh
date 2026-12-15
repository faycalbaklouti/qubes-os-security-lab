#!/bin/bash
# restore.sh: paranoid-mode restore of the backup that setup.sh made (run with a dom0 GUI session up)
. /root/completion-20261212/EXP-U17-REV2/lib.sh
echo "=== RESTORE: paranoid-mode restore of the backup that holds $RESTORED ==="
hdr
run_cmd "loginctl list-sessions --no-legend | grep seat0"
run_cmd "qvm-start --skip-if-running $BKSRC"
run_cmd "qvm-run -p $BKSRC 'ls -l /home/user/untrusted-backup.qubes'"
run_cmd "qvm-backup-restore --paranoid-mode --auto-close -d $BKSRC -p $L/bkpass /home/user/untrusted-backup.qubes"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM $RESTORED; qvm-features $RESTORED; qvm-tags $RESTORED"
run_cmd "qvm-shutdown --wait $BKSRC"
echo SCRIPT_DONE restore
