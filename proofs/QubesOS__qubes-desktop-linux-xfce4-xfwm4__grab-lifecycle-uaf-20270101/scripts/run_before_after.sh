#!/bin/bash
# runs inside localhost/w7-1-02-xfwm4-build:f41 with /fix (this lane) and /work (w53-xfwm4-verify, ro) mounted
S=/fix/out/scripts/run_all_asan.sh
$S before-run1 /work/build/xfwm4-4.18.0-asan/src/xfwm4
for i in 1 2 3; do $S after-run$i /fix/build-patched-asan/src/xfwm4; done
echo ALL-DONE
