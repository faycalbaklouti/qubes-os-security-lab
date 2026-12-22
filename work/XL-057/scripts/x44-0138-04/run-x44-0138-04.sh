#!/bin/bash
set -euo pipefail

cleanup() {
    xl destroy test-pv64-xl057-dmop >/dev/null 2>&1 || true
    xl destroy test-hvm64-xl057-dmop >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "=== ENVIRONMENT ==="
date -u
hostname
echo "dom0_boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run: $(cat /sys/kernel/mm/ksm/run)"
xl info | grep -E "xen_version|xen_extra|cc_compiler|build_id|virt_caps|xen_commandline"
xl dmesg | grep -E "Xen version|Speculative|Hardware hints|XPTI" || true

gcc -O2 -Wall -Wextra -Werror /root/x44-0138-04/set_target.c -o /root/x44-0138-04/set_target -lxenctrl
rm -rf /opt/xtf/tests/xl057-dmop
cp -r /root/x44-0138-04/xl057-dmop /opt/xtf/tests/xl057-dmop
make -C /opt/xtf TESTS=tests/xl057-dmop -j4

echo "=== STOCK XTF NORMAL-USE BASELINE ==="
/opt/xtf/xtf-runner --results-mode=logfile test-pv64-example
/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example

cd /opt/xtf

for run in 1 2 3; do
    echo ""
    echo "=== X44-0138-04 LIVE RUN $run ==="
    cleanup
    rm -f /var/log/xen/console/guest-test-hvm64-xl057-dmop.log
    rm -f /var/log/xen/console/guest-test-pv64-xl057-dmop.log

    xl create -F /opt/xtf/tests/xl057-dmop/test-hvm64-xl057-dmop.cfg >/tmp/hvm-dmop-$run.out 2>&1 &
    HVM_PID=$!

    for _ in $(seq 1 100); do
        if grep -q "XL057-HVM-TARGET: ready" /var/log/xen/console/guest-test-hvm64-xl057-dmop.log 2>/dev/null; then
            break
        fi
        sleep 0.05
    done

    TARGET_DOMID=$(xl domid test-hvm64-xl057-dmop)
    echo "target_domid=$TARGET_DOMID"

    sed "s|^name = .*|name = \"test-pv64-xl057-dmop\"|" /opt/xtf/tests/xl057-dmop/test-pv64-xl057-dmop.cfg > /tmp/pv-unlinked.cfg
    echo "extra = \"$TARGET_DOMID unlinked\"" >> /tmp/pv-unlinked.cfg
    rm -f /var/log/xen/console/guest-test-pv64-xl057-dmop.log
    xl create -F /tmp/pv-unlinked.cfg >/tmp/pv-unlinked-$run.out 2>&1
    cat /var/log/xen/console/guest-test-pv64-xl057-dmop.log

    xl pause "$TARGET_DOMID"

    sed "s|^name = .*|name = \"test-pv64-xl057-dmop\"|" /opt/xtf/tests/xl057-dmop/test-pv64-xl057-dmop.cfg > /tmp/pv-linked.cfg
    echo "extra = \"$TARGET_DOMID linked\"" >> /tmp/pv-linked.cfg
    rm -f /var/log/xen/console/guest-test-pv64-xl057-dmop.log
    xl create -p /tmp/pv-linked.cfg
    STUB_DOMID=$(xl domid test-pv64-xl057-dmop)
    /root/x44-0138-04/set_target "$STUB_DOMID" "$TARGET_DOMID"
    xl unpause "$STUB_DOMID"

    for _ in $(seq 1 100); do
        if ! xl list "$STUB_DOMID" >/dev/null 2>&1; then
            break
        fi
        sleep 0.05
    done
    cat /var/log/xen/console/guest-test-pv64-xl057-dmop.log

    xl unpause "$TARGET_DOMID"
    wait "$HVM_PID"
    cat /var/log/xen/console/guest-test-hvm64-xl057-dmop.log
done

echo "=== XEN DMESG TAIL ==="
xl dmesg | tail -n 20
