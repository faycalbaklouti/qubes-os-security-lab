#!/bin/bash
# runs inside localhost/w7-1-02-xfwm4-build:f41 with /fix and /work (ro) mounted
run() { label=$1; export XFWM4=$2 TRACE_DIR=/fix/out/$label; mkdir -p $TRACE_DIR
  echo "=== regression $label ($XFWM4)"
  dbus-run-session -- python3 /fix/out/scripts/run_regression.py 2>&1 | grep -E '^(\[PASS\]|\[FAIL\]|regression failures|Traceback|  File|[A-Za-z]*Error)' | tee $TRACE_DIR/regression-summary.txt
}
run regression-unpatched-asan /work/build/xfwm4-4.18.0-asan/src/xfwm4
LIFECYCLE=1 run regression-patched-asan /fix/build-patched-asan/src/xfwm4
LIFECYCLE=1 run regression-patched-rel /fix/build-patched-rel/src/xfwm4
echo ALL-DONE
