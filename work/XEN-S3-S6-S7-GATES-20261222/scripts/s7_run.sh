#!/bin/bash
set -euo pipefail

echo "=== S7 live verification on unmodified $(hostname) ($(xl info | awk '/xen_version/{print $3}')) ==="
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo NA)"
xl info | grep -E "xen_version|build_id"
echo "--- Stock xenstored quotas ---"
xenstore-control quota

BIN=/opt/xtf/tests/s7-xs-quota/test-pv64-s7-xs-quota
cat > /tmp/s7-dom.cfg << EOF
name = "s7-dom"
type = "pv"
memory = 32
vcpus = 1
kernel = "$BIN"
on_crash = "destroy"
EOF

cleanup() {
  xl destroy s7-dom 2>/dev/null || true
  xenstore-rm /s7ctrl 2>/dev/null || true
  rm -f /tmp/s7-dom.cfg /tmp/s7-mr.txt
}
trap cleanup EXIT

XSPID=$(pidof xenstored)
echo "xenstored pid=$XSPID"

snap() {
  local label="$1"
  local domid="$2"
  echo "[SNAP $label]"
  grep -E "^(VmSize|VmRSS|RssAnon|VmData):" "/proc/$XSPID/status"
  rm -f /tmp/s7-mr.txt
  xenstore-control memreport /tmp/s7-mr.txt >/dev/null
  head -n 1 /tmp/s7-mr.txt
  grep -E "struct transaction " /tmp/s7-mr.txt | head -n 10 || true
  if [ "$domid" != "-" ]; then
    xenstore-control quota "$domid" | grep -E "^(Domain|nodes|memory|transactions|transaction-nodes|path-max)"
  fi
}

wait_ready() {
  local domid="$1"
  for _ in $(seq 1 100); do
    if [ "$(xenstore-read "/local/domain/$domid/data/s7_state" 2>/dev/null || true)" = "READY" ]; then
      return 0
    fi
    sleep 0.1
  done
  echo "ERROR: s7-dom not READY"
  return 1
}

run_cmd() {
  local domid="$1"
  local seq="$2"
  local cmd="$3"
  xenstore-write "/local/domain/$domid/data/s7_cmd" "$cmd"
  xenstore-write "/local/domain/$domid/data/s7_seq" "$seq"
  for _ in $(seq 1 300); do
    if [ "$(xenstore-read "/local/domain/$domid/data/s7_done_seq" 2>/dev/null || true)" = "$seq" ]; then
      xenstore-read "/local/domain/$domid/data/s7_res"
      return 0
    fi
    sleep 0.1
  done
  echo "TIMEOUT"
  return 1
}

xl create /tmp/s7-dom.cfg
DOM=$(xl domid s7-dom)
wait_ready "$DOM"
echo "Created unprivileged PV64 s7-dom=$DOM"

echo "--- Creating 1030 dom0-owned readable control nodes under /s7ctrl ---"
xenstore-write /s7ctrl ""
xenstore-chmod /s7ctrl n0 "r$DOM"
python3 - "$DOM" << 'PYEOF'
import subprocess, sys
dom = sys.argv[1]
args = []
for i in range(1030):
    args.extend([f"/s7ctrl/n{i:04d}", "0123456789abcdef"])
for off in range(0, len(args), 200):
    subprocess.run(["xenstore-write"] + args[off:off+200], check=True)
PYEOF

snap "BASELINE_BEFORE" "$DOM"

echo "--- PHASE A1 (Normal-use control): 1 tx reading 1030 EXISTING nodes ---"
echo "RESULT: $(run_cmd "$DOM" 1 "ctrl_existing 1030")"
snap "DURING_CTRL_EXISTING" "$DOM"
echo "ABORT: $(run_cmd "$DOM" 2 "abort_all")"
snap "AFTER_CTRL_EXISTING" "$DOM"

echo "--- PHASE A2 (Normal-use control): 1 tx writing 1030 NEW nodes (hits ACC_NODES=1000) ---"
echo "RESULT: $(run_cmd "$DOM" 3 "ctrl_write 1030")"
snap "DURING_CTRL_WRITE" "$DOM"
echo "ABORT: $(run_cmd "$DOM" 4 "abort_all")"
snap "AFTER_CTRL_WRITE" "$DOM"

xenstore-rm /s7ctrl

echo "--- PHASE B (Single tx >1024 missing paths): 1 tx reading 2000 distinct 1900-byte missing paths ---"
snap "BEFORE_MISSING_SINGLE" "$DOM"
echo "RESULT: $(run_cmd "$DOM" 5 "missing_single 2000")"
snap "DURING_MISSING_SINGLE" "$DOM"
echo "ABORT: $(run_cmd "$DOM" 6 "abort_all")"
snap "AFTER_MISSING_SINGLE" "$DOM"

echo "--- PHASE C (Multi-tx ACC_MEM bypass, RFC msg00880): 5 concurrent txs x 1000 distinct 1900-byte missing paths = 5000 records ---"
snap "BEFORE_MISSING_MULTI" "$DOM"
echo "RESULT: $(run_cmd "$DOM" 7 "missing_multi 5 1000")"
snap "DURING_MISSING_MULTI_5x1000" "$DOM"
echo "ABORT: $(run_cmd "$DOM" 8 "abort_all")"
snap "AFTER_MISSING_MULTI_ABORT" "$DOM"

echo "--- Check syslog/journalctl for any quota warnings on dom $DOM ---"
journalctl -u xenstored --no-pager -n 20 2>/dev/null || true

echo "--- Clean guest shutdown ---"
xenstore-write "/local/domain/$DOM/data/s7_cmd" "quit"
xenstore-write "/local/domain/$DOM/data/s7_seq" "9"
sleep 0.5
snap "AFTER_DOM_DESTROY" "-"
echo "=== S7 DONE ==="
