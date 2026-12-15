set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) tag=U2-regression-after-patched-upgrade"
rpm -q qubes-release qubes-dist-upgrade lvm2 qubes-core-dom0 2>&1 | paste -sd' '
echo "## devices file"; cat /etc/lvm/devices/system.devices 2>&1 | grep -v '^#'
echo "## thin pool and a few volumes"; lvs --nohints qubes_dom0 2>&1 | head -8
echo "## qvm-pool list"; qvm-pool list 2>&1
echo "## create, start, run, shut down a qube in vm-pool"
qvm-create -t fedora-41-xfce -l red u25-regr 2>&1; echo "create rc=$?"
timeout 900 qvm-start u25-regr 2>&1; echo "start rc=$?"
qvm-run -p u25-regr 'echo REGR-OK; df -h /rw | tail -1' 2>&1; echo "run rc=$?"
qvm-shutdown --wait --timeout 300 u25-regr 2>&1; echo "shutdown rc=$?"
qvm-volume info u25-regr:private 2>&1 | grep -E 'pool|vid|size|revisions'
echo "## backup of the new qube"
printf 'u25test\n' > /root/u25/pp
timeout 900 qvm-backup --yes --passphrase-file /root/u25/pp /var/tmp u25-regr > /root/u25/backup.out 2>&1; echo "backup rc=$?"; tail -2 /root/u25/backup.out
ls -la /var/tmp/ | grep qubes-backup | tail -1
rm -f /var/tmp/qubes-backup-* /root/u25/pp
qvm-remove -f u25-regr 2>&1; echo "remove rc=$?"
echo "## template features after the upgrade (stage 5 sync)"; qvm-features fedora-41-xfce 2>&1 | grep -E "^(os-version|os-distribution|template-name|qrexec|supported-service.qubes-firewall)" | head -6
echo "## qvm-block list"; qvm-block list 2>&1
echo "## running: $(qvm-ls --running --raw-list | paste -sd' ')"
echo "## lvm lines in the qubesd journal since boot"; journalctl -b -u qubesd --no-pager -o short-iso 2>/dev/null | grep -i -E 'lvm|duplicate|u25_guestvg' | tail -5; echo "(end)"
