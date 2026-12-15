#!/bin/bash
exec 2>&1
echo "=== EXP-U51 diag-2 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

L=/root/completion-20261212/EXP-U51/logs
echo "### 80-vmupdate ARM 1 section without progress-bar lines"
sed -n '/ARM 1/,/ARM 2/p' $L/80-vmupdate.log | tr '\r' '\n' | grep -v -E 'it/s\]|s/it\]|%\|' | cut -c1-200 | head -40
echo "### dom0 update logs"
ls -la --time-style=+%H:%M /var/log/qubes/qubes-update/ 2>/dev/null | tail -6
for f in $(ls -t /var/log/qubes/qubes-update/*fedora-44* 2>/dev/null | head -2); do echo "== $f"; tail -n 25 $f | cut -c1-200; done
echo "### installed vmupdate: what --restart covers"
D=$(python3 -c "import vmupdate, os; print(os.path.dirname(vmupdate.__file__))"); echo $D
grep -n -E "def apply_updates_to_appvm|def get_derived_vm_to_apply|apply_to_sys|servicevm|derived_vms|DispVM|is_outdated|restart_vms|def restart|shutdown_domains|klass" $D/vmupdate.py | cut -c1-170 | head -60
echo "### template now"
xl list fedora-44-xfce 2>&1 | tail -1; tail -n 6 /var/log/xen/console/guest-fedora-44-xfce.log | cut -c1-170

