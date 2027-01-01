#!/bin/bash
# usage: run_all_asan.sh <label> <xfwm4 binary> ; runs the three case scripts, traces in /fix/out/<label>/
label=$1; export XFWM4=$2; export TRACE_DIR=/fix/out/$label
mkdir -p $TRACE_DIR
for s in run_asan_cases.py run_asan_cases2.py run_asan_cases3.py; do
  echo "=== $s ($label, $XFWM4)"
  dbus-run-session -- python3 /fix/out/scripts/$s
done 2>&1 | tee $TRACE_DIR/summary.txt
echo "ASAN_ERROR_LOGS: $(grep -l 'ERROR: AddressSanitizer' $TRACE_DIR/*.log 2>/dev/null | wc -l)" | tee -a $TRACE_DIR/summary.txt
