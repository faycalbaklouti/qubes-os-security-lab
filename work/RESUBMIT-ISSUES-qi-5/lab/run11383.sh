#!/bin/bash
cd /root/completion-20261212/qi5-11383 || exit 1
run() { echo; echo "\$ $*"; eval "$@"; }
{
echo "== $(date -u +%FT%TZ) verify-only with a missing private volume (qubes-issues#11383)"
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "$(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info xen_version 2>/dev/null)"
rpm -q python3-qubesadmin qubes-core-admin-client qubes-core-dom0
echo "Qubes OS runs here as a KVM guest (nested virtualization)."
echo
echo "######## steps as written in the issue"
run "qvm-create --label red backup-test"
run "qvm-firewall backup-test add accept dsthost=192.0.2.1"
run "echo test-passphrase > pass"
run "qvm-backup -p pass -y backup-test.bk backup-test"
run "python3 drop_private.py backup-test.bk backup-test-missing.bk"
run "qvm-backup-restore --verify-only --passphrase-file pass backup-test-missing.bk; echo \"exit code: \$?\""
echo
echo "######## control: the complete backup"
run "qvm-backup-restore --verify-only --passphrase-file pass backup-test.bk; echo \"exit code: \$?\""
echo
echo "######## what the two files hold"
run "tar -tif backup-test.bk"
run "tar -tif backup-test-missing.bk"
echo
echo "######## a qube without a firewall rule: its whole directory goes with the private volume"
run "qvm-create --label red backup-test2"
run "qvm-backup -p pass -y backup-test2.bk backup-test2"
run "python3 drop_private.py backup-test2.bk backup-test2-missing.bk"
run "tar -tif backup-test2.bk"
run "tar -tif backup-test2-missing.bk"
run "qvm-backup-restore --verify-only --passphrase-file pass backup-test2-missing.bk; echo \"exit code: \$?\""
echo
echo "######## cleanup"
run "qvm-remove -f backup-test backup-test2"
run "qvm-ls --raw-list | grep -c backup-test"
rm -f backup-test.bk backup-test-missing.bk backup-test2.bk backup-test2-missing.bk pass
echo "== $(date -u +%FT%TZ) DONE"
} > run11383.log 2>&1
