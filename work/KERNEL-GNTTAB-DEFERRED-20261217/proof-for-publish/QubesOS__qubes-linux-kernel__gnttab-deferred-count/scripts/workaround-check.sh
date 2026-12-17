#!/bin/bash
# dom0 (testhost): check the workaround's mechanism with security-misc's own
# panic-on-oops script and unit (copied from its source) in a throwaway
# standalone qube: kernel.warn_limit after boot, without and with
# panic-on-oops=0 in kernelopts.
set -u
Q=standalone-test
D=/root/gnttab-test
LOG=$D/runs/W1-workaround
mkdir -p "$LOG"
exec > "$LOG/workaround.log" 2>&1
echo "start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
qvm-check -q $Q 2>/dev/null || qvm-create --class StandaloneVM --template fedora-44-xfce --label red $Q
qvm-prefs $Q netvm ''
qvm-prefs $Q memory 800
qvm-prefs $Q maxmem 0
qvm-prefs $Q include_in_backups False
qvm-start $Q
qvm-run -q -u root --pass-io $Q 'mkdir -p /usr/libexec/security-misc && cat > /usr/libexec/security-misc/panic-on-oops && chmod 755 /usr/libexec/security-misc/panic-on-oops' < $D/security-misc/panic-on-oops
qvm-run -q -u root --pass-io $Q 'cat > /usr/lib/systemd/system/panic-on-oops.service && systemctl daemon-reload && systemctl enable panic-on-oops.service' < $D/security-misc/panic-on-oops.service
qvm-shutdown --wait --timeout 60 $Q
echo "== boot 1: kernelopts '$(qvm-prefs $Q kernelopts)'"
qvm-start $Q
sleep 15
qvm-run -q -u root -p $Q 'cat /proc/cmdline; sysctl kernel.warn_limit kernel.oops_limit; systemctl is-active panic-on-oops.service; systemctl show -p ConditionResult panic-on-oops.service'
qvm-shutdown --wait --timeout 60 $Q
qvm-prefs $Q kernelopts "$(qvm-prefs $Q kernelopts) panic-on-oops=0"
echo "== boot 2: kernelopts '$(qvm-prefs $Q kernelopts)'"
qvm-start $Q
sleep 15
qvm-run -q -u root -p $Q 'cat /proc/cmdline; sysctl kernel.warn_limit kernel.oops_limit; systemctl is-active panic-on-oops.service; systemctl show -p ConditionResult panic-on-oops.service'
qvm-shutdown --wait --timeout 60 $Q
qvm-remove -f $Q && echo "removed $Q"
echo "== DispVM kernelopts inheritance (qubesd code)"
python3 - <<'PY'
import inspect, qubes.vm.dispvm as d
src = inspect.getsource(d)
for word in ('kernelopts', '_copy_properties', 'clone_properties', 'template.'):
    for i, line in enumerate(src.splitlines(), 1):
        if word in line:
            print(i, line.strip())
PY
echo "end=$(date -u +%FT%TZ)"
echo CHECK_DONE
