#!/bin/bash
set -euo pipefail
K=/srv/qubes-lab/xenlab
QMP=/srv/qubes-lab/runs/completion-20261212/XL-039/scripts/qmp_lapic.py
VM=${1:-XL-039-r43}
SOCK="$K/run/$VM/qmp.sock"

"$K/bin/xenlab" ssh "$VM" '
set -euo pipefail
for d in $(xl list | awk "NR>2 {print \$2}"); do
  xl destroy "$d" 2>/dev/null || true
done
xl vcpu-pin 0 all 0,2-3
echo "=== VM HOST AND XEN VERSIONS ==="
hostname
cat /proc/sys/kernel/random/boot_id
uname -a
echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
xl info
' < /dev/null
echo "=== SERIAL BOOT APIC LINES ==="
grep -a -iE "Xen version|Command line|TSC deadline|Using local APIC|calibrating APIC|host bus clock|bus_scale|Platform timer|Detected" "$K/run/$VM/serial.log" | tr -d '\r' | head -n 40 || true
echo "host_ksm=$(cat /sys/kernel/mm/ksm/run)"
echo "=== XENLAB VM INFO ==="
cat "$K/run/$VM/info"

echo ""
echo "=== NORMAL-USE CHECK: selftest PV64 & HVM64 pinned to CPU 1 ==="
"$K/bin/xenlab" ssh "$VM" '
set -euo pipefail
for env in pv64 hvm64; do
  cfg="/tmp/selftest-${env}.cfg"
  grep -v "^cpus" "/opt/xtf/tests/selftest/test-${env}-selftest.cfg" > "$cfg"
  echo "cpus = \"1\"" >> "$cfg"
  echo "--- selftest $env ---"
  timeout 30 xl create -c "$cfg"
done
' < /dev/null

echo ""
echo "=== NORMAL-USE CHECK: 50ms singleshot timer PV64 & HVM64 pinned to CPU 1 ==="
"$K/bin/xenlab" ssh "$VM" '
set -euo pipefail
for env in pv64 hvm64; do
  rm -f "/var/log/xen/console/guest-xl039-normal-${env}.log"
  cfg="/tmp/normal-${env}.cfg"
  grep -v "^name" "/opt/xtf/tests/xl039-tmict/test-${env}-xl039-tmict.cfg" > "$cfg"
  echo "name = \"xl039-normal-${env}\"" >> "$cfg"
  echo "cpus = \"1\"" >> "$cfg"
  xl create -p "$cfg"
  domid=$(xl domid "xl039-normal-${env}")
  xenstore-write "/local/domain/${domid}/xl039_mode" "normal"
  xenstore-write "/local/domain/${domid}/xl039_delta_hex" "2faf080"
  xenstore-write "/local/domain/${domid}/xl039_abs_hex" "0"
  xl unpause "$domid"
  for _ in $(seq 1 50); do
    xl domid "xl039-normal-${env}" >/dev/null 2>&1 || break
    sleep 0.1
  done
  echo "--- guest-xl039-normal-${env}.log ---"
  cat "/var/log/xen/console/guest-xl039-normal-${env}.log"
  xl destroy "$domid" 2>/dev/null || true
done
' < /dev/null

run_far_case() {
  local label=$1 env=$2 mode=$3 delta_hex=$4 use_abs=${5:-0}
  echo ""
  echo "============================================================"
  echo "CASE: $label (env=$env mode=$mode hex=0x$delta_hex abs=$use_abs)"
  echo "============================================================"
  "$K/bin/xenlab" ssh "$VM" "
    set -euo pipefail
    xl vcpu-pin 0 all 0,2-3
    xl destroy xl039-far 2>/dev/null || true
    xl destroy xl039-probe 2>/dev/null || true
    rm -f /var/log/xen/console/guest-xl039-far.log /var/log/xen/console/guest-xl039-probe.log
    cfg=/tmp/far.cfg
    grep -v '^name' '/opt/xtf/tests/xl039-tmict/test-${env}-xl039-tmict.cfg' > \"\$cfg\"
    echo 'name = \"xl039-far\"' >> \"\$cfg\"
    echo 'cpus = \"1\"' >> \"\$cfg\"
    xl create -p \"\$cfg\"
    domid=\$(xl domid xl039-far)
    xenstore-write \"/local/domain/\${domid}/xl039_mode\" \"${mode}\"
    if [ \"${use_abs}\" = 1 ]; then
      xenstore-write \"/local/domain/\${domid}/xl039_delta_hex\" \"0\"
      xenstore-write \"/local/domain/\${domid}/xl039_abs_hex\" \"${delta_hex}\"
    else
      xenstore-write \"/local/domain/\${domid}/xl039_delta_hex\" \"${delta_hex}\"
      xenstore-write \"/local/domain/\${domid}/xl039_abs_hex\" \"0\"
    fi
    xl unpause \"\$domid\"
    sleep 0.2
    echo '--- guest-xl039-far.log ---'
    cat /var/log/xen/console/guest-xl039-far.log 2>/dev/null || true
  " < /dev/null

  echo "--- QMP info lapic CPU 1 samples ---"
  for s in 0 0.5 0.7 1.0 0.8 0.8; do
    [ "$s" = 0 ] || sleep "$s"
    ts=$(date -u +%T.%3N)
    line=$(python3 "$QMP" "$SOCK" "info lapic" 1 | grep -E "LVTT|Timer" | tr '\n' ' ')
    echo "[$ts] $line"
  done

  echo "--- xl debug-keys a (CPU01) & xl vcpu-list ---"
  "$K/bin/xenlab" ssh "$VM" '
    xl dmesg -c >/dev/null
    xl debug-keys a
    sleep 0.1
    xl dmesg | awk "/CPU01:/,/CPU02:/"
    xl vcpu-list
  ' < /dev/null

  echo "--- Probe guest pinned to CPU 1 ---"
  "$K/bin/xenlab" ssh "$VM" '
    set -euo pipefail
    pcfg=/tmp/probe.cfg
    grep -v "^name" /opt/xtf/tests/xl039-tmict/test-pv64-xl039-tmict.cfg > "$pcfg"
    echo "name = \"xl039-probe\"" >> "$pcfg"
    echo "cpus = \"1\"" >> "$pcfg"
    xl create -p "$pcfg"
    pdom=$(xl domid xl039-probe)
    xenstore-write "/local/domain/${pdom}/xl039_mode" "probe"
    xenstore-write "/local/domain/${pdom}/xl039_delta_hex" "0"
    xenstore-write "/local/domain/${pdom}/xl039_abs_hex" "0"
    xl unpause "$pdom"
    t0=$(date +%s%3N)
    done_ok=0
    for _ in $(seq 1 100); do
      if ! xl domid xl039-probe >/dev/null 2>&1; then
        done_ok=1
        break
      fi
      sleep 0.1
    done
    t1=$(date +%s%3N)
    echo "probe_exited=$done_ok wall_ms=$((t1 - t0))"
    cat /var/log/xen/console/guest-xl039-probe.log 2>/dev/null || true
    xl destroy xl039-probe 2>/dev/null || true
    xl destroy xl039-far 2>/dev/null || true
  ' < /dev/null
}

run_far_case "control_W_minus_1s" pv64 sshot 3fffc4653600 0
run_far_case "wrap_W_plus_2p5s" pv64 sshot 40009502f900 0
run_far_case "wrap_2p60_plus_2p5s" pv64 sshot 100000009502f900 0
run_far_case "wrap_2p60_plus_100ms" pv64 sshot 1000000005f5e100 0
run_far_case "wrap_2p60_plus_0" pv64 sshot 1000000000000000 0
run_far_case "wrap_W_plus_100us" pv64 sshot 4000000186a0 0
run_far_case "wrap_5days" pv64 sshot 18899f1800000 0
run_far_case "wrap_2p50_plus_2p5s" pv64 sshot 400009502f900 0
run_far_case "wrap_W_plus_2p5s_set_timer_op" pv64 set_timer_op 40009502f900 0
run_far_case "wrap_2p60_plus_2p5s_hvm64" hvm64 sshot 100000009502f900 0
run_far_case "wrap_W_plus_2p5s_periodic" pv64 periodic 40009502f900 0
run_far_case "stime_max_minus_1" pv64 sshot 7ffffffffffffffe 1
