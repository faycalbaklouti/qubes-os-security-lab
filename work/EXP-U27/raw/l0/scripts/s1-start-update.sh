
L=/root/completion-20261212/EXP-U27; mkdir -p $L; cd $L
{ date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id; } > boot-ids.log
qvm-prefs sys-usb autostart False
qvm-shutdown --wait --timeout 120 sys-usb 2>&1 | tail -2
free -m | head -2
xl list
nohup qubes-dom0-update -y --enablerepo=qubes-dom0-security-testing > $L/dom0-update.log 2>&1 &
echo dom0-update-pid=$!
