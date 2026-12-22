#!/bin/bash
set -euo pipefail
VM=$1
GSI=${2:-11}

echo "=================================================================="
echo "SUITE 1 (X44-0146-01 benign verification) on VM=$VM"
echo "=================================================================="

xenlab ssh "$VM" "rm -rf /opt/xtf/tests/xl015n-pirq-norm" < /dev/null
xenlab copy "$VM" /srv/qubes-lab/runs/completion-20261212/XL-015N/scripts/xl015n-pirq-norm /opt/xtf/tests/
xenlab copy "$VM" /srv/qubes-lab/runs/completion-20261212/XL-015N/scripts/stub_grant.c /root/stub_grant.c

run_three() {
    local label=$1
    echo "--- [$VM : $label] info, ksm, symbols, source preconditions ---"
    xenlab ssh "$VM" bash -s << EOF
set -euo pipefail
echo "dom0_boot_id=\$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm=\$(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E "^(xen_version|xen_extra|virt_caps|xen_commandline|cc_compiler|build_id)"
gcc -O2 -Wall -Wextra /root/stub_grant.c -lxenctrl -o /root/stub_grant
make -C /opt/xtf -j4 TESTS=tests/xl015n-pirq-norm >/dev/null

for SYMS in /usr/lib/debug/xen-syms-*; do
    if [ -f "\$SYMS" ] && [[ "\$SYMS" != *.map ]]; then
        echo "Symbols in \$SYMS:"
        nm "\$SYMS" | grep -E " (allocate_pirq|allocate_and_map_gsi_pirq|allocate_and_map_msi_pirq|map_domain_pirq|clear_domain_irq_pirq|cleanup_domain_irq_pirq|unmap_domain_pirq|free_domain_pirqs)\\$" || true
    fi
done

for SRC in /usr/src/xen-4.22.0 /usr/src/xen-4.19.6; do
    if [ -d "\$SRC" ]; then
        echo "Source tree: \$SRC"
        grep -n "if ( pirq < 0 || pirq >= d->nr_pirqs" "\$SRC/xen/arch/x86/irq.c"
        grep -n -A3 "#define domain_irq_to_pirq" "\$SRC/xen/arch/x86/include/asm/irq.h"
    fi
done

echo "--- Stock XTF baseline checks ---"
cd /opt/xtf
./xtf-runner --results-mode=logfile test-pv64-example
./xtf-runner --results-mode=logfile test-hvm64-example

for iter in 1 2 3; do
    echo "--- Benign stubdom-target GSI lifecycle run \$iter/3 ---"
    rm -f /var/log/xen/console/guest-xl015n-hvm-target.log
    cat > /tmp/xl015n-tgt.cfg << 'TCFG'
name = "xl015n-hvm-target"
type = "hvm"
memory = 128
vcpus = 1
firmware_override = "/opt/xtf/tests/example/test-hvm64-example"
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
TCFG
    xl create -p /tmp/xl015n-tgt.cfg >/dev/null
    TDOM=\$(xl domid xl015n-hvm-target)

    rm -f /var/log/xen/console/guest-xl015n-pv-stub.log
    cat > /tmp/xl015n-stub.cfg << SCFG
name = "xl015n-pv-stub"
type = "pv"
memory = 64
vcpus = 1
kernel = "/opt/xtf/tests/xl015n-pirq-norm/test-pv64-xl015n-pirq-norm"
extra = "\$TDOM $GSI"
on_poweroff = "destroy"
on_reboot = "destroy"
on_crash = "destroy"
SCFG
    xl create -p /tmp/xl015n-stub.cfg >/dev/null
    SDOM=\$(xl domid xl015n-pv-stub)

    /root/stub_grant "\$SDOM" "\$TDOM" "$GSI"
    xl unpause "\$SDOM"
    for _ in \$(seq 1 50); do
        xl list "\$SDOM" >/dev/null 2>&1 || break
        sleep 0.1
    done
    grep -E "BENIGN_STUBDOM_GSI_OK|Test result:" /var/log/xen/console/guest-xl015n-pv-stub.log | tr -d '\r'

    xl unpause "\$TDOM"
    for _ in \$(seq 1 50); do
        xl list "\$TDOM" >/dev/null 2>&1 || break
        sleep 0.1
    done
    grep -E "Hello World|Test result:" /var/log/xen/console/guest-xl015n-hvm-target.log | tr -d '\r'
done
EOF
}

run_three "debug"
xenlab reboot "$VM" release
run_three "release"
