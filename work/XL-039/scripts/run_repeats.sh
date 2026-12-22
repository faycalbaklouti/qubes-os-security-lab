#!/bin/bash
set -euo pipefail
K=/srv/qubes-lab/xenlab
QMP=/srv/qubes-lab/runs/completion-20261212/XL-039/scripts/qmp_lapic.py
VM=${1:-XL-039-r43}
SOCK="$K/run/$VM/qmp.sock"

sample_case() {
  local label=$1 env=$2 mode=$3 delta_hex=$4 use_abs=${5:-0} samples=${6:-15} step=${7:-0.2}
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
    sleep 0.15
    cat /var/log/xen/console/guest-xl039-far.log 2>/dev/null || true
  " < /dev/null

  echo "--- QMP info lapic CPU 1 ---"
  local i
  for i in $(seq 1 "$samples"); do
    ts=$(date -u +%T.%3N)
    line=$(python3 "$QMP" "$SOCK" "info lapic" 1 | grep -E "^LVTT|^Timer" | tr '\n' ' ')
    echo "[$ts] $line"
    [ "$i" -eq "$samples" ] || sleep "$step"
  done

  echo "--- xl debug-keys a (CPU01) & probe ---"
  "$K/bin/xenlab" ssh "$VM" '
    xl dmesg -c >/dev/null
    xl debug-keys a
    sleep 0.1
    xl dmesg | awk "/CPU01:/,/CPU02:/"
    xl vcpu-list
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
    grep -E "tick=|Test result:" /var/log/xen/console/guest-xl039-probe.log 2>/dev/null || true
    xl destroy xl039-probe 2>/dev/null || true
    xl destroy xl039-far 2>/dev/null || true
  ' < /dev/null
}

echo "=== 3X REPEAT RUNS ON $VM ==="
sample_case "repeat1_W_plus_1p5s" pv64 sshot 400059682f00 0 10 0.25
sample_case "repeat2_W_plus_1p5s" pv64 sshot 400059682f00 0 10 0.25
sample_case "repeat3_W_plus_1p5s" pv64 sshot 400059682f00 0 10 0.25
sample_case "tiny_W_plus_10us" pv64 sshot 400000002710 0 4 0.25
sample_case "tiny_W_plus_1us" pv64 sshot 4000000003e8 0 4 0.25
sample_case "tiny_W_plus_0" pv64 sshot 400000000000 0 4 0.25
sample_case "neg_stime_bit63" pv64 sshot 8000000000000000 1 4 0.25
