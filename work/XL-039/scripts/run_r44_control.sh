#!/bin/bash
set -euo pipefail
K=/srv/qubes-lab/xenlab
QMP=/srv/qubes-lab/runs/completion-20261212/XL-039/scripts/qmp_lapic.py
S=/srv/qubes-lab/runs/completion-20261212/XL-039/scripts
VM=XL-039-r44

cleanup() {
  "$K/bin/xenlab" stop "$VM" 2>/dev/null || true
}
trap cleanup EXIT

sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
XEN_ARGS="tdt=0 apic_verbosity=verbose" "$K/bin/xenlab" start "$VM" xen44 release
SOCK="$K/run/$VM/qmp.sock"

echo "=== XEN44 INFO ==="
cat "$K/run/$VM/info"
echo "host_ksm=$(cat /sys/kernel/mm/ksm/run)"
"$K/bin/xenlab" ssh "$VM" '
hostname
cat /proc/sys/kernel/random/boot_id
uname -a
echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
xl info
echo "=== XL DMESG APIC ==="
xl dmesg | grep -iE "Xen version|Command line|TSC deadline|Using local APIC|calibrating APIC|host bus clock|bus_scale|Platform timer|Detected"
echo "=== OBJDUMP REPROGRAM_TIMER XEN44 ==="
objdump -d --disassemble=reprogram_timer /usr/lib/debug/xen-syms-4.22.0
' < /dev/null

"$K/bin/xenlab" copy "$VM" "$S/xl039-tmict" /opt/xtf/tests/
"$K/bin/xenlab" ssh "$VM" 'make -C /opt/xtf -j4 2>&1 | tail -n 10; xl vcpu-pin 0 all 0,2-3' < /dev/null

run_r44_case() {
  local label=$1 env=$2 mode=$3 delta_hex=$4
  echo ""
  echo "============================================================"
  echo "XEN44 CONTROL CASE: $label (env=$env mode=$mode hex=0x$delta_hex)"
  echo "============================================================"
  "$K/bin/xenlab" ssh "$VM" "
    set -euo pipefail
    xl vcpu-pin 0 all 0,2-3
    xl destroy xl039-far 2>/dev/null || true
    rm -f /var/log/xen/console/guest-xl039-far.log
    cfg=/tmp/far.cfg
    grep -v '^name' '/opt/xtf/tests/xl039-tmict/test-${env}-xl039-tmict.cfg' > \"\$cfg\"
    echo 'name = \"xl039-far\"' >> \"\$cfg\"
    echo 'cpus = \"1\"' >> \"\$cfg\"
    xl create -p \"\$cfg\"
    domid=\$(xl domid xl039-far)
    xenstore-write \"/local/domain/\${domid}/xl039_mode\" \"${mode}\"
    xenstore-write \"/local/domain/\${domid}/xl039_delta_hex\" \"${delta_hex}\"
    xenstore-write \"/local/domain/\${domid}/xl039_abs_hex\" \"0\"
    xl unpause \"\$domid\"
    sleep 0.2
    cat /var/log/xen/console/guest-xl039-far.log 2>/dev/null || true
  " < /dev/null

  echo "--- QMP info lapic CPU 1 ---"
  for s in 0 0.5 0.7 1.0 0.8; do
    [ "$s" = 0 ] || sleep "$s"
    ts=$(date -u +%T.%3N)
    line=$(python3 "$QMP" "$SOCK" "info lapic" 1 | grep -E "^LVTT|^Timer" | tr '\n' ' ')
    echo "[$ts] $line"
  done

  "$K/bin/xenlab" ssh "$VM" '
    xl dmesg -c >/dev/null
    xl debug-keys a
    sleep 0.1
    xl dmesg | awk "/CPU01:/,/CPU02:/"
    xl destroy xl039-far 2>/dev/null || true
  ' < /dev/null
}

run_r44_case "r44_wrap_W_plus_2p5s" pv64 sshot 40009502f900
run_r44_case "r44_wrap_2p60_plus_2p5s" pv64 sshot 100000009502f900
run_r44_case "r44_wrap_W_plus_2p5s_set_timer_op" pv64 set_timer_op 40009502f900
run_r44_case "r44_wrap_2p60_plus_2p5s_hvm64" hvm64 sshot 100000009502f900
