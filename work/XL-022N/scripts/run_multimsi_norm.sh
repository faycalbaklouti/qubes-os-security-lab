#!/bin/bash
set -euo pipefail

DOMCTL_VER=${1:?usage: run_multimsi_norm.sh <domctl_ver_hex>}
BDF="0000:00:04.0"
BUS=0x00
DEVFN=0x20

echo "=== ENV ==="
echo "hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run) kernel=$(uname -r)"
xl info | grep -E '^(xen_version|xen_major|xen_minor|xen_extra|virt_caps|cc_compiler|build_id|nr_cpus|total_memory|xen_commandline)'
echo "=== VT-d / IntRemap lines in xl dmesg ==="
xl dmesg | grep -iE 'vt-d|iommu|interrupt remapping|dmar' | head -n 20
echo "=== PCI device $BDF MSI capability ==="
lspci -vv -s "$BDF" | grep -E '^(00:04\.0|\s*Capabilities:.*MSI|\s*Kernel driver)'

modprobe xen-pciback
if ! xl pci-assignable-list | grep -q "$BDF"; then
    xl pci-assignable-add "$BDF"
fi
echo "=== pci-assignable-list ==="
xl pci-assignable-list

gcc -O2 -Wall -Wextra /root/stub_target.c -lxenctrl -o /usr/local/bin/stub_target
make -C /opt/xtf TESTS=tests/xl022n-multimsi-norm -j4

echo "=== Normal-use baseline XTF HVM64 check ==="
/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example

for iter in 1 2 3; do
    echo "=== RUN $iter/3 (domctl_ver=$DOMCTL_VER) ==="
    xl destroy xl022n-stub 2>/dev/null || true
    xl destroy xl022n-hvm 2>/dev/null || true
    rm -f /var/log/xen/console/guest-xl022n-stub.log

    cat > /tmp/xl022n-hvm.cfg <<HVM
name = "xl022n-hvm"
type = "hvm"
kernel = "/opt/xtf/tests/example/test-hvm64-example"
memory = 128
vcpus = 1
passthrough = "enabled"
pci = [ "$BDF" ]
HVM
    xl create -p /tmp/xl022n-hvm.cfg
    TARGET_DOMID=$(xl domid xl022n-hvm)
    echo "TARGET_DOMID=$TARGET_DOMID"
    xl pci-list xl022n-hvm

    cat > /tmp/xl022n-stub.cfg <<STUB
name = "xl022n-stub"
type = "pv"
kernel = "/opt/xtf/tests/xl022n-multimsi-norm/test-pv64-xl022n-multimsi-norm"
memory = 32
vcpus = 1
extra = "$TARGET_DOMID $BUS $DEVFN $DOMCTL_VER"
on_crash = "destroy"
on_poweroff = "destroy"
on_reboot = "destroy"
STUB
    xl create -p /tmp/xl022n-stub.cfg
    STUB_DOMID=$(xl domid xl022n-stub)
    echo "STUB_DOMID=$STUB_DOMID"
    /usr/local/bin/stub_target "$STUB_DOMID" "$TARGET_DOMID"
    xl unpause xl022n-stub

    for _ in $(seq 1 60); do
        if ! xl domid xl022n-stub >/dev/null 2>&1; then
            break
        fi
        sleep 0.2
    done
    sleep 0.3
    echo "--- stubdom console log (run $iter) ---"
    cat /var/log/xen/console/guest-xl022n-stub.log

    xl destroy xl022n-hvm
    echo "--- xl list after run $iter teardown ---"
    xl list
done

echo "=== Recent xl dmesg secondary-MSI unmap lines ==="
xl dmesg | grep -E "trying to unmap secondary MSI|forcing unbind|MSI pirq|BUG|Panic" | tail -n 20 || true
