#!/usr/bin/env bash
set -euo pipefail

R=/srv/qubes-lab/runs/completion-20261212/XL-063
S=$R/scripts
L=$R/logs
XENLAB=/srv/qubes-lab/xenlab/bin/xenlab

cleanup() {
    for vm in XL-063-r44 XL-063-fep XL-063-r43; do
        if [ -d "/srv/qubes-lab/xenlab/run/$vm" ]; then
            "$XENLAB" stop "$vm" >/dev/null 2>&1 || true
        fi
    done
}
trap cleanup EXIT

wait_slot() {
    while :; do
        local cap n
        cap=$(sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 12 2>&1 || true)
        n=$("$XENLAB" list --running | awk '/^running / { sub("/.*", "", $2); print $2 }')
        if [[ "$cap" == *"CAPACITY OK"* ]] && [ "${n:-8}" -lt 8 ]; then
            echo "$cap (xenlab running=$n/8)"
            return 0
        fi
        sleep 15
    done
}

wait_slot
echo "=== STEP 1 STARTING ==="

{
    echo "=== STEP 1: STOCK XEN 4.22.0 (r44) RELEASE & DEBUG + DISASSEMBLY ==="
    "$XENLAB" start XL-063-r44 xen44 release
    cat /srv/qubes-lab/xenlab/run/XL-063-r44/info
    cat /srv/qubes-lab/xenlab/run/XL-063-r44/boot

    "$XENLAB" copy XL-063-r44 "$S/xl063-pextr" /opt/xtf/tests/
    "$XENLAB" copy XL-063-r44 "$S/xl063-fpu-check" /opt/xtf/tests/
    "$XENLAB" copy XL-063-r44 "$S/disasm_xen_syms.py" /root/disasm_xen_syms.py

    "$XENLAB" ssh XL-063-r44 "
        set -e
        hostname
        cat /proc/sys/kernel/random/boot_id
        uname -a
        echo -n 'dom0 ksm/run: '; cat /sys/kernel/mm/ksm/run
        xl info
        xen-cpuid
        make -C /opt/xtf -j4
        python3 /root/disasm_xen_syms.py /usr/lib/debug/xen-syms-4.22.0 xen44-release
        python3 /root/disasm_xen_syms.py '/usr/lib/debug/xen-syms-4.22.0~debug' xen44-debug
    " < /dev/null

    echo "--- Stock xen44 release normal-use & native checks ---"
    "$XENLAB" xtf XL-063-r44 test-hvm64-example || true
    "$XENLAB" xtf XL-063-r44 test-pv64-example || true
    "$XENLAB" xtf XL-063-r44 test-hvm64-fpu-exception-emulation || true
    "$XENLAB" xtf XL-063-r44 test-hvm64-xl063-pextr || true
    "$XENLAB" xtf XL-063-r44 test-hvm64-xl063-fpu-check || true
    "$XENLAB" ssh XL-063-r44 "cat /var/log/xen/console/guest-test-hvm64-xl063-pextr.log /var/log/xen/console/guest-test-hvm64-xl063-fpu-check.log" < /dev/null

    echo "--- Stock xen44 release runtime CPU offline/online check ---"
    "$XENLAB" ssh XL-063-r44 "
        xen-hptool cpu-offline 3
        xen-hptool cpu-online 3
        xl dmesg | tail -n 25
    " < /dev/null

    echo "--- Rebooting XL-063-r44 into stock xen44 debug ---"
    "$XENLAB" reboot XL-063-r44 debug
    "$XENLAB" ssh XL-063-r44 "
        cat /proc/sys/kernel/random/boot_id
        echo -n 'dom0 ksm/run: '; cat /sys/kernel/mm/ksm/run
        xl info | grep -E 'xen_version|xen_extra|debug|build_id|xen_commandline|cc_compiler'
    " < /dev/null
    "$XENLAB" xtf XL-063-r44 test-hvm64-example || true
    "$XENLAB" xtf XL-063-r44 test-pv64-example || true
    "$XENLAB" xtf XL-063-r44 test-hvm64-xl063-pextr || true
    "$XENLAB" xtf XL-063-r44 test-hvm64-xl063-fpu-check || true
    "$XENLAB" dmesg XL-063-r44 | tail -n 40
    "$XENLAB" stop XL-063-r44
} > "$L/02-xen44-stock-and-codegen.log" 2>&1
echo "=== STEP 1 DONE ==="

wait_slot
echo "=== STEP 2 STARTING ==="

{
    echo "=== STEP 2: XEN 4.22.0 (r44) WITH CONFIG_HVM_FEP=y + hvm_fep (3x REPEATS + NORMAL-USE + DEBUG) ==="
    XEN_ARGS='hvm_fep' "$XENLAB" start XL-063-fep xen44 release
    "$XENLAB" copy XL-063-fep "$S/xl063-pextr" /opt/xtf/tests/
    "$XENLAB" copy XL-063-fep "$S/xl063-fpu-check" /opt/xtf/tests/

    "$XENLAB" ssh XL-063-fep "
        set -e
        make -C /opt/xtf -j4
        for b in release debug; do
            sed -i '/CONFIG_UNSUPPORTED/d; /CONFIG_HVM_FEP/d' /usr/src/xen-build/\$b/.config
            printf 'CONFIG_UNSUPPORTED=y\nCONFIG_HVM_FEP=y\n' >> /usr/src/xen-build/\$b/.config
            make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/\$b olddefconfig
            grep '^CONFIG_HVM_FEP=y' /usr/src/xen-build/\$b/.config
            make -C /usr/src/xen-4.22.0/xen O=/usr/src/xen-build/\$b -j4
        done
        cp /usr/src/xen-build/release/xen.gz /boot/xen-4.22.0.gz
        cp /usr/src/xen-build/release/xen-syms /usr/lib/debug/xen-syms-4.22.0
        cp /usr/src/xen-build/release/xen-syms.map /usr/lib/debug/xen-syms-4.22.0.map
        cp /usr/src/xen-build/debug/xen.gz '/boot/xen-4.22.0~debug.gz'
        cp /usr/src/xen-build/debug/xen-syms '/usr/lib/debug/xen-syms-4.22.0~debug'
        cp /usr/src/xen-build/debug/xen-syms.map '/usr/lib/debug/xen-syms-4.22.0~debug.map'
        sync
    " < /dev/null

    "$XENLAB" reboot XL-063-fep release
    cat /srv/qubes-lab/xenlab/run/XL-063-fep/info
    cat /srv/qubes-lab/xenlab/run/XL-063-fep/boot
    "$XENLAB" ssh XL-063-fep "
        hostname
        cat /proc/sys/kernel/random/boot_id
        echo -n 'dom0 ksm/run: '; cat /sys/kernel/mm/ksm/run
        xl info
        xl dmesg | grep -i -E 'Xen version|Command line|HVM Forced Emulation'
    " < /dev/null

    for run in 1 2 3; do
        echo "=== xen44 release + hvm_fep RUN $run ==="
        "$XENLAB" ssh XL-063-fep "rm -f /var/log/xen/console/guest-test-hvm64-xl063-pextr.log /var/log/xen/console/guest-test-hvm64-xl063-fpu-check.log" < /dev/null
        rc_pextr=0
        "$XENLAB" xtf XL-063-fep test-hvm64-xl063-pextr || rc_pextr=$?
        echo "test-hvm64-xl063-pextr exit_code=$rc_pextr"
        "$XENLAB" ssh XL-063-fep "cat /var/log/xen/console/guest-test-hvm64-xl063-pextr.log" < /dev/null

        rc_fpu=0
        "$XENLAB" xtf XL-063-fep test-hvm64-xl063-fpu-check || rc_fpu=$?
        echo "test-hvm64-xl063-fpu-check exit_code=$rc_fpu"
        "$XENLAB" ssh XL-063-fep "cat /var/log/xen/console/guest-test-hvm64-xl063-fpu-check.log" < /dev/null
    done

    echo "=== xen44 release + hvm_fep normal-use checks ==="
    "$XENLAB" xtf XL-063-fep test-hvm64-example
    "$XENLAB" xtf XL-063-fep test-pv64-example
    "$XENLAB" xtf XL-063-fep test-hvm64-fpu-exception-emulation
    "$XENLAB" ssh XL-063-fep "cat /var/log/xen/console/guest-test-hvm64-fpu-exception-emulation.log" < /dev/null

    echo "=== xen44 debug + hvm_fep verification ==="
    "$XENLAB" reboot XL-063-fep debug
    "$XENLAB" ssh XL-063-fep "
        cat /proc/sys/kernel/random/boot_id
        echo -n 'dom0 ksm/run: '; cat /sys/kernel/mm/ksm/run
        xl info | grep -E 'xen_version|xen_extra|build_id|xen_commandline'
        xl dmesg | grep -i -E 'Xen version|Command line|HVM Forced Emulation'
        rm -f /var/log/xen/console/guest-test-hvm64-xl063-pextr.log /var/log/xen/console/guest-test-hvm64-xl063-fpu-check.log
    " < /dev/null
    rc_dbg_pextr=0
    "$XENLAB" xtf XL-063-fep test-hvm64-xl063-pextr || rc_dbg_pextr=$?
    echo "debug test-hvm64-xl063-pextr exit_code=$rc_dbg_pextr"
    "$XENLAB" ssh XL-063-fep "cat /var/log/xen/console/guest-test-hvm64-xl063-pextr.log" < /dev/null
    rc_dbg_fpu=0
    "$XENLAB" xtf XL-063-fep test-hvm64-xl063-fpu-check || rc_dbg_fpu=$?
    echo "debug test-hvm64-xl063-fpu-check exit_code=$rc_dbg_fpu"
    "$XENLAB" ssh XL-063-fep "cat /var/log/xen/console/guest-test-hvm64-xl063-fpu-check.log" < /dev/null
    "$XENLAB" xtf XL-063-fep test-hvm64-example || true
    "$XENLAB" dmesg XL-063-fep | tail -n 45
    "$XENLAB" stop XL-063-fep
} > "$L/03-xen44-fep-3x-and-normal.log" 2>&1
echo "=== STEP 2 DONE ==="

wait_slot
echo "=== STEP 3 STARTING ==="

{
    echo "=== STEP 3: XEN 4.19.6 (r43) STOCK + CONFIG_HVM_FEP=y 3x REPEATS + NORMAL-USE ==="
    XEN_ARGS='hvm_fep' "$XENLAB" start XL-063-r43 xen43 release
    cat /srv/qubes-lab/xenlab/run/XL-063-r43/info
    cat /srv/qubes-lab/xenlab/run/XL-063-r43/boot

    "$XENLAB" copy XL-063-r43 "$S/xl063-pextr" /opt/xtf/tests/
    "$XENLAB" copy XL-063-r43 "$S/xl063-fpu-check" /opt/xtf/tests/
    "$XENLAB" copy XL-063-r43 "$S/disasm_xen_syms.py" /root/disasm_xen_syms.py

    "$XENLAB" ssh XL-063-r43 "
        set -e
        hostname
        cat /proc/sys/kernel/random/boot_id
        uname -a
        echo -n 'dom0 ksm/run: '; cat /sys/kernel/mm/ksm/run
        xl info
        xen-cpuid
        make -C /opt/xtf -j4
        python3 /root/disasm_xen_syms.py /usr/lib/debug/xen-syms-4.19.6 xen43-release
    " < /dev/null

    echo "--- Stock xen43 release normal-use & native checks ---"
    "$XENLAB" xtf XL-063-r43 test-hvm64-example || true
    "$XENLAB" xtf XL-063-r43 test-pv64-example || true
    "$XENLAB" xtf XL-063-r43 test-hvm64-xl063-pextr || true
    "$XENLAB" xtf XL-063-r43 test-hvm64-xl063-fpu-check || true
    "$XENLAB" ssh XL-063-r43 "cat /var/log/xen/console/guest-test-hvm64-xl063-pextr.log /var/log/xen/console/guest-test-hvm64-xl063-fpu-check.log" < /dev/null

    echo "--- Rebuilding xen43 release with CONFIG_HVM_FEP=y ---"
    "$XENLAB" ssh XL-063-r43 "
        set -e
        sed -i '/CONFIG_UNSUPPORTED/d; /CONFIG_HVM_FEP/d' /usr/src/xen-build/release/.config
        printf 'CONFIG_UNSUPPORTED=y\nCONFIG_HVM_FEP=y\n' >> /usr/src/xen-build/release/.config
        make -C /usr/src/xen-4.19.6/xen O=/usr/src/xen-build/release olddefconfig
        grep '^CONFIG_HVM_FEP=y' /usr/src/xen-build/release/.config
        make -C /usr/src/xen-4.19.6/xen O=/usr/src/xen-build/release -j4
        cp /usr/src/xen-build/release/xen.gz /boot/xen-4.19.6.gz
        cp /usr/src/xen-build/release/xen-syms /usr/lib/debug/xen-syms-4.19.6
        cp /usr/src/xen-build/release/xen-syms.map /usr/lib/debug/xen-syms-4.19.6.map
        sync
    " < /dev/null
    "$XENLAB" reboot XL-063-r43 release
    "$XENLAB" ssh XL-063-r43 "
        cat /proc/sys/kernel/random/boot_id
        echo -n 'dom0 ksm/run: '; cat /sys/kernel/mm/ksm/run
        xl dmesg | grep -i -E 'Xen version|Command line|HVM Forced Emulation'
    " < /dev/null

    for run in 1 2 3; do
        echo "=== xen43 release + hvm_fep RUN $run ==="
        "$XENLAB" ssh XL-063-r43 "rm -f /var/log/xen/console/guest-test-hvm64-xl063-pextr.log" < /dev/null
        rc_pextr=0
        "$XENLAB" xtf XL-063-r43 test-hvm64-xl063-pextr || rc_pextr=$?
        echo "xen43 test-hvm64-xl063-pextr exit_code=$rc_pextr"
        "$XENLAB" ssh XL-063-r43 "cat /var/log/xen/console/guest-test-hvm64-xl063-pextr.log" < /dev/null
    done
    rc_r43_fpu=0
    "$XENLAB" xtf XL-063-r43 test-hvm64-xl063-fpu-check || rc_r43_fpu=$?
    echo "xen43 fep test-hvm64-xl063-fpu-check exit_code=$rc_r43_fpu"
    "$XENLAB" ssh XL-063-r43 "cat /var/log/xen/console/guest-test-hvm64-xl063-fpu-check.log" < /dev/null
    "$XENLAB" xtf XL-063-r43 test-hvm64-example || true
    "$XENLAB" xtf XL-063-r43 test-pv64-example || true
    "$XENLAB" stop XL-063-r43
} > "$L/04-xen43-stock-and-fep.log" 2>&1

echo "ALL_XENLAB_STEPS_COMPLETE"
