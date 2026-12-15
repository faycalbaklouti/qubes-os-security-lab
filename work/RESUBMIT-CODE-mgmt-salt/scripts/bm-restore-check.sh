hostname; cat /proc/sys/kernel/random/boot_id; date -u +%FT%TZ
echo "--- other lanes' paranoid restore material"
ls -la /root/e2e/sriov-restore-live /root/e2e/EXP-U53-ver 2>&1 | head -40
grep -l -r -i 'paranoid' /root/e2e/sriov-restore-live /root/e2e/EXP-U53-ver /root/e2e/EXP-U33 2>/dev/null | head -10
echo "--- swap log mentions"
grep -i -E 'paranoid|restore' /root/e2e/SWAP.log | tail -8 | cut -c1-260
echo "--- which templates carry the admin client"
qvm-start --skip-if-running e2e-rcms-store
qvm-run -p e2e-rcms-store 'rpm -q qubes-core-admin-client python3-qubesadmin qubes-mgmt-salt-vm-connector scrypt xterm; command -v qvm-backup-restore' 2>&1
qvm-shutdown --wait e2e-rcms-store
qvm-start e2e-rcms-tpl-debian
qvm-run -p e2e-rcms-tpl-debian 'dpkg -l qubes-core-admin-client python3-qubesadmin qubes-mgmt-salt-vm-connector scrypt xterm 2>&1 | tail -6; command -v qvm-backup-restore' 2>&1
qvm-shutdown --wait e2e-rcms-tpl-debian
echo "--- templates and dvms on the host"
qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,STATE | grep -E 'TemplateVM|dvm'
qvm-ls --raw-data --fields NAME,STATE,CLASS | grep -E '^(disp-mgmt-)?e2e-rcms-'
