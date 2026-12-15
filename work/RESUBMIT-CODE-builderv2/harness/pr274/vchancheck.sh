#!/bin/sh
# Runs in dom0: what was going on when the builder qube's admin.vm.CurrentState call timed out (14:00:55 and 14:44:01 UTC)?
for t in "14:00" "14:44"; do
    echo "===== around $t"
    journalctl --since "2026-12-15 $t:00" --until "2026-12-15 $t:59" --no-pager 2>/dev/null | grep -i -E "qrexec|vchan|memory|qmemman|oom|admin.vm.CurrentState|disp" | grep -v -E "pam_unix|appmenus" | head -20
done
echo "===== xl dmesg tail"
xl dmesg | tail -15
echo "===== qrexec log of the builder qube"
tail -15 /var/log/qubes/qrexec.work-qubesos.log 2>/dev/null
grep -h -i -E "vchan|timeout" /var/log/qubes/qrexec.work-qubesos.log 2>/dev/null | tail -5
echo "===== dom0 load and memory now"
uptime; free -m | head -2; xl info | grep -E "free_memory|total_memory"
