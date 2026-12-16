#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
exec > "$d/logs/restore.log" 2>&1
set -x
qvm-check "$M" || echo "$M does not exist before the restore"
f=$(ls "$d"/backup/qubes-* | head -n 1)
qvm-check "$STORE" || qvm-create --class AppVM --template fedora-44-xfce --label gray "$STORE"
qvm-prefs "$STORE" netvm ''
inner="/home/user/QubesIncoming/dom0/${f##*/}"
qvm-run -p --no-gui "$STORE" "test -f $inner" || qvm-copy-to-vm "$STORE" "$f"
qvm-run -p --no-gui "$STORE" "ls -l $inner"
. "$d/prefs.sh"
trap mdvm_restore EXIT
qubes-prefs management_dispvm "$DVM"
sh "$d/guid-for.sh" disp-backup-restore > "$d/logs/guid-for.log" 2>&1 &
rc=0
hostname
flock /root/e2e/LOCK.display unshare --uts sh -c 'hostname dom0 && exec qvm-backup-restore "$@"' restore --paranoid-mode --auto-close --passphrase-file "$d/backup.pass" -d "$STORE" "$inner" || rc=$?
echo "RESTORE_RC=$rc"
cat "$d/logs/guid-for.log"
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE "$M"
qvm-tags "$M" list
qvm-prefs "$M" klass
qvm-prefs "$M" template
qvm-check disp-backup-restore || echo "the restore disposable is gone"
qvm-shutdown --wait "$STORE"
