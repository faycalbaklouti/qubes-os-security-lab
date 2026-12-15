hostname; cat /proc/sys/kernel/random/boot_id; date -u +%FT%TZ
echo "--- other lane's recipe"
cat /root/e2e/sriov-restore-live/live-restore.sh
echo "--- its log"
cut -c1-300 /root/e2e/sriov-restore-live/live-restore.log
echo "--- debian template"
qvm-start --skip-if-running e2e-rcms-tpl-debian < /dev/null
qvm-run -p e2e-rcms-tpl-debian 'dpkg -l qubes-core-admin-client python3-qubesadmin qubes-mgmt-salt-vm-connector scrypt xterm 2>&1 | tail -6; command -v qvm-backup-restore' < /dev/null 2>&1
qvm-shutdown --wait e2e-rcms-tpl-debian < /dev/null
qvm-shutdown --wait e2e-rcms-store < /dev/null
echo "--- templates and dvms on the host"
qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,STATE < /dev/null | grep -E 'TemplateVM|dvm'
qvm-ls --raw-data --fields NAME,STATE,CLASS < /dev/null | grep -E '^(disp-mgmt-)?e2e-rcms-'
echo CHECK2_DONE
