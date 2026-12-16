#!/bin/bash
# What must keep working on the default pool. Every "rc=" is the exit status of the command itself.
set -u
. /root/t/lib.sh
TPL=$(qubes-prefs default_template); Q=test-app; START=$(date '+%F %T')
echo "## normal use start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; rpm -q lvm2 qubes-core-dom0 qubes-dist-upgrade | paste -sd' '
echo "running: $(qvm-ls --running --raw-list | paste -sd' ')"
echo "devices file:"; devfile
echo "=== 1: create, start, use and shut down a qube on the default pool"
qvm-create --class AppVM --template "$TPL" --label green --prop netvm= --prop memory=500 --prop maxmem=500 $Q; echo "   create rc=$?"
timeout 900 qvm-start $Q; echo "   start rc=$?"; wait_qrexec $Q
timeout 120 qvm-run -p $Q 'echo it-runs; findmnt -no SOURCE,FSTYPE /rw; df -h --output=size /rw | tail -1' 2>&1 | sed 's/^/   | /'; echo "   run rc=${PIPESTATUS[0]}"
stop_vm $Q; echo "   state: $(qvm-ls --raw-data --fields NAME,STATE $Q | tr '|' ' ')"
echo "=== 2: grow its private volume to 3 GiB"
qvm-volume extend $Q:private 3221225472; echo "   extend rc=$?"
timeout 900 qvm-start $Q; echo "   start rc=$?"; wait_qrexec $Q
timeout 120 qvm-run -p $Q 'df -h --output=size /rw | tail -1' 2>&1 | sed 's/^/   | size of \/rw now: /'
stop_vm $Q
echo "=== 3: clone it and remove the clone"
qvm-clone $Q test-clone > /tmp/t-op.out 2>&1; echo "   clone rc=$?"; tail -1 /tmp/t-op.out | sed 's/^/   | /'
qvm-remove -f test-clone; echo "   remove of the clone rc=$?"
echo "=== 4: back it up and verify the backup"
rm -rf /root/t/bak; mkdir -p /root/t/bak; echo backuppass > /root/t/bak/pp
timeout 1200 qvm-backup --yes --passphrase-file /root/t/bak/pp /root/t/bak $Q < /dev/null > /root/t/bak/backup.out 2>&1; echo "   backup rc=$?"
tail -n 2 /root/t/bak/backup.out | sed 's/^/   | /'
BAK=$(ls -t /root/t/bak/qubes-* 2>/dev/null | head -1)
if [ -n "$BAK" ]; then
    echo y | timeout 1200 qvm-backup-restore --verify-only --passphrase-file /root/t/bak/pp "$BAK" > /root/t/bak/verify.out 2>&1; echo "   verify-only rc=${PIPESTATUS[1]}"
    grep -E 'Verifying|Done|rror' /root/t/bak/verify.out | head -5 | sed 's/^/   | /'
else
    echo "   no backup file, verify not run"
fi
rm -rf /root/t/bak
echo "=== 5: a disposable (gets a new ephemeral volatile volume)"
timeout 900 qvm-run -p --dispvm=default-dvm 'echo disposable-runs' 2>&1 | tail -2 | sed 's/^/   | /'; echo "   disposable rc=${PIPESTATUS[0]}"
echo "=== 6: remove the qube"
qvm-remove -f $Q; echo "   remove rc=$?"
echo "=== 7: LVM and qubesd afterwards"
lvmdevices --check 2>&1 | sed 's/^ */   | /'; echo "   lvmdevices --check rc=${PIPESTATUS[0]}"
echo "devices file:"; devfile
echo "   LVM lines in the journal of qubesd since the start: $(journalctl -u qubesd --since "$START" --no-pager 2>/dev/null | grep -ciE 'lvm|multiple vgs|volume group')"
echo "NORMAL USE DONE $(date -u +%FT%TZ)"
