#!/bin/bash
set -euo pipefail

echo "=== DOM0 IDENTITY & KSM ==="
echo "dom0_hostname=$(hostname)"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
echo "rpm_xen_hypervisor=$(rpm -q xen-hypervisor 2>&1 || echo 'N/A (Debian xenlab dom0; built from source)')"

echo "=== XL INFO ==="
xl info

echo "=== XL DMESG (XEN BANNER & VT-D) ==="
xl dmesg | grep -E "Xen version|Command line|ACPI: DMAR|IRQ limits|Intel VT-d|Interrupt remapping"

echo "=== LSPCI -NN ==="
lspci -nn

modprobe xen-pciback 2>/dev/null || true
if ! xl pci-assignable-list | grep -q "0000:00:05.0"; then
    xl pci-assignable-add 0000:00:05.0
fi
xl pci-assignable-list

make -C /opt/xtf TESTS='tests/xl023-hvm-normal tests/xl023-dm-normal' -j4 > /dev/null

echo "=== XTF BASELINE EXAMPLES ==="
cd /opt/xtf
./xtf-runner --results-mode=logfile test-pv64-example
./xtf-runner --results-mode=logfile test-hvm64-example

for iter in 1 2 3; do
    echo "=== NORMAL-USE PASSTHROUGH CYCLE $iter ==="
    rm -f /var/log/xen/console/guest-xl023-hvm-norm-${iter}.log /var/log/xen/console/guest-xl023-dm-norm-${iter}.log

    cat > /tmp/xl023-hvm-norm.cfg <<EOF
name = "xl023-hvm-norm-${iter}"
type = "hvm"
vcpus = 1
memory = 128
firmware_override = "/opt/xtf/tests/xl023-hvm-normal/test-hvm64-xl023-hvm-normal"
pci = [ "0000:00:05.0" ]
on_reboot = "destroy"
on_crash = "destroy"
EOF

    xl create /tmp/xl023-hvm-norm.cfg
    hvm_id=$(xl domid "xl023-hvm-norm-${iter}")
    echo "started xl023-hvm-norm-${iter} domid=${hvm_id}"
    xl pci-list "xl023-hvm-norm-${iter}"

    sleep 0.3

    cat > /tmp/xl023-dm-norm.cfg <<EOF
name = "xl023-dm-norm-${iter}"
type = "pv"
vcpus = 1
memory = 64
kernel = "/opt/xtf/tests/xl023-dm-normal/test-pv64-xl023-dm-normal"
extra = "target=${hvm_id} devfn=0x28 table_base=0xfeb50000 gtable=0xf1100000"
on_reboot = "destroy"
on_crash = "destroy"
EOF

    xl create -p /tmp/xl023-dm-norm.cfg
    dm_id=$(xl domid "xl023-dm-norm-${iter}")
    python3 /root/set_target.py "$dm_id" "$hvm_id"
    xl unpause "xl023-dm-norm-${iter}"

    for _ in $(seq 1 40); do
        if ! xl list "xl023-hvm-norm-${iter}" >/dev/null 2>&1 && ! xl list "xl023-dm-norm-${iter}" >/dev/null 2>&1; then
            break
        fi
        sleep 0.25
    done

    xl destroy "xl023-dm-norm-${iter}" 2>/dev/null || true
    xl destroy "xl023-hvm-norm-${iter}" 2>/dev/null || true

    echo "--- guest-xl023-hvm-norm-${iter}.log ---"
    cat "/var/log/xen/console/guest-xl023-hvm-norm-${iter}.log" || true
    echo "--- guest-xl023-dm-norm-${iter}.log ---"
    cat "/var/log/xen/console/guest-xl023-dm-norm-${iter}.log" || true
done
