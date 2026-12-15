set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) tag=U2-regression-backup-verify"
ls -la /var/tmp/qubes-2026-12-13T040704
printf 'u25test\n' > /root/u25/pp
timeout 900 qvm-backup-restore --verify-only --passphrase-file /root/u25/pp -y /var/tmp/qubes-2026-12-13T040704 > /root/u25/verify.out 2>&1; echo "verify-only rc=$?"
grep -v '^\s*$' /root/u25/verify.out | tail -6
rm -f /var/tmp/qubes-2026-12-13T040704 /root/u25/pp /root/u25/verify.out /root/u25/backup.out; ls /var/tmp | grep -c '^qubes-' 
