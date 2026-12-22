#!/bin/bash
set -euo pipefail
V=/srv/e2e/XL-015N/vm_iommu.sh
R=/srv/qubes-lab/runs/completion-20261212/XL-015N

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
$V start vtd-r44 vtd xen44 release 22551 "iommu=force loglvl=info guest_loglvl=none/warning"
$V copy vtd-r44 "$R/scripts/edu_fault_ctrl.c" /tmp/edu_fault_ctrl.c

$V ssh vtd-r44 bash -s << 'EOF' | tee "$R/logs/x44-0154-01-vtd-r44-control.log"
set -euo pipefail
echo "=== ENVIRONMENT (unmodified stock xen44 release, Intel VT-d control) ==="
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E "^(host|release|nr_cpus|virt_caps|xen_version|xen_extra|xen_commandline|cc_compiler|build_id)"
xenhypfs cat /params/loglvl; echo
xenhypfs cat /params/guest_loglvl; echo
xl dmesg | grep -iE "VT-d|Intel|Std\. Loglevel|Guest Loglevel" || true

cd /opt/xtf
./xtf-runner --results-mode=logfile test-pv64-example
./xtf-runner --results-mode=logfile test-hvm64-example

modprobe xen-pciback
xl pci-assignable-add 0000:00:04.0 2>/dev/null || true

cat > /tmp/assign_dev.c << 'CEOF'
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <xenctrl.h>

int main(int argc, char **argv)
{
    if (argc != 4) return 2;
    uint32_t domid = (uint32_t)strtoul(argv[1], NULL, 0);
    uint32_t sbdf = (uint32_t)strtoul(argv[2], NULL, 0);
    int mode = atoi(argv[3]);
    xc_interface *xch = xc_interface_open(NULL, NULL, 0);
    if (!xch) return 1;
    int rc = mode ? xc_assign_device(xch, domid, sbdf, 0) : xc_deassign_device(xch, domid, sbdf);
    printf("dev_op mode=%d dom=%u sbdf=%#x rc=%d\n", mode, domid, sbdf, rc);
    xc_interface_close(xch);
    return rc ? 1 : 0;
}
CEOF
gcc -O2 /tmp/assign_dev.c -lxenctrl -o /tmp/assign_dev
gcc -O2 -Wall -Wextra /tmp/edu_fault_ctrl.c -o /tmp/edu_fault_ctrl

cat > /tmp/holder.cfg << 'CFG'
name = "xl015n-vtd-holder"
type = "pv"
memory = 64
vcpus = 1
passthrough = "sync_pt"
kernel = "/opt/xtf/tests/example/test-pv64-example"
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
CFG
xl create -p /tmp/holder.cfg >/dev/null
DOM=$(xl domid xl015n-vtd-holder)
/tmp/assign_dev "$DOM" 0x00000020 1
setpci -s 00:04.0 04.w=0006
echo "Before 15 bounded EDU DMA writes: 00:04.0 PCI_COMMAND=$(setpci -s 00:04.0 04.w)"

xl dmesg -c >/dev/null
/tmp/edu_fault_ctrl 15
sleep 0.3

echo "After 15 bounded EDU DMA writes: 00:04.0 PCI_COMMAND=$(setpci -s 00:04.0 04.w)"
echo "=== VT-d xl dmesg (XENLOG_G_WARNING rate-limited under guest_loglvl=none/warning) ==="
xl dmesg
echo "=== COUNT OF VT-d DMAR LINES PRINTED ==="
xl dmesg | grep -c "DMAR:" || true

/tmp/assign_dev "$DOM" 0x00000020 0
xl destroy xl015n-vtd-holder
EOF

cp /srv/e2e/XL-015N/vtd-r44/serial.log "$R/logs/x44-0154-01-vtd-r44-serial.log"
$V stop vtd-r44
