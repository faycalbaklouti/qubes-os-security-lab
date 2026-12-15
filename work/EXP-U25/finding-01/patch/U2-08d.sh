set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) tag=U2-regression-backup-and-verify"
echo "## (the first verify attempt used an option qvm-backup-restore does not have, -y, and its cleanup removed that backup; redone here)"
qvm-backup-restore --help 2>&1 | grep -E -- '--verify-only|--yes|--skip-broken' | head -3
qvm-create -t fedora-41-xfce -l red u25-regr2 2>&1; echo "create rc=$?"
printf 'u25test\n' > /root/u25/pp
timeout 900 qvm-backup --yes --passphrase-file /root/u25/pp /var/tmp u25-regr2 > /root/u25/backup.out 2>&1; echo "backup rc=$?"
f=$(ls -t /var/tmp/qubes-20* | head -1); ls -la "$f"
qvm-remove -f u25-regr2 2>&1; echo "remove rc=$?"
echo y | timeout 900 qvm-backup-restore --verify-only --passphrase-file /root/u25/pp "$f" > /root/u25/verify.out 2>&1; echo "verify-only rc=$?"
grep -v '^\s*$' /root/u25/verify.out | tail -8
rm -f "$f" /root/u25/pp /root/u25/verify.out /root/u25/backup.out; echo "backups left in /var/tmp: $(ls /var/tmp | grep -c '^qubes-20')"
