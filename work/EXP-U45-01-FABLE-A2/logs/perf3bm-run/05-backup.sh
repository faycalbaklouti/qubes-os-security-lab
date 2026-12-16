#!/bin/sh
set -eu
. /root/e2e/U45A2/env.sh
exec > "$d/logs/backup.log" 2>&1
set -x
qvm-create --class AppVM --template "$T" --label red "$M"
qvm-prefs "$M" netvm ''
qvm-run -p -u root --no-gui "$M" 'mkdir -p /rw/usrlocal/etc/qubes-rpc && cat > /rw/usrlocal/etc/qubes-rpc/qubes.AnsibleVM && chmod 755 /rw/usrlocal/etc/qubes-rpc/qubes.AnsibleVM && ls -l /usr/local/etc/qubes-rpc/' < "$d/service-from-backup.sh"
qvm-shutdown --wait "$M"
mkdir -p "$d/backup"
printf '%s\n' 'lab-backup-passphrase' > "$d/backup.pass"
qvm-backup --yes --passphrase-file "$d/backup.pass" "$d/backup" "$M"
ls -l "$d/backup"
qvm-remove --force "$M"
qvm-check "$M" || echo "$M removed before the restore"
