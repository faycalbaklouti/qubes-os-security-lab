#!/bin/bash
F=/out/crashes/mainwm-default-1-timeout-1e76c346cc9bd4df636b4123ab8f371049af78ea
ls -la $F
python3 /work/harness/u22_decode.py $F | cut -c1-160 | head -60
echo "=== timed replay (mainwm, default variant, wm on)"
ID=tmo; . /work/harness/worker-common.sh; set_variant default; export U22_BUILD=main U22_WM=1
start_x
( time timeout 60 /work/build/mainwm/guid_fuzz -detect_leaks=0 -timeout=50 $F ) 2>&1 | grep -E "Executed|real|U22-|ERROR|SUMMARY" | head
stop_x
echo "=== same with log level 2: last lines and line count"
set_variant verbose; start_x
timeout 60 /work/build/mainwm/guid_fuzz -detect_leaks=0 -timeout=50 $F > /tmp/tmo.log 2>&1
wc -l /tmp/tmo.log; grep -v "^ErrorHandler\|^  *\(Major\|Minor\|Resource\|Failed\|Current\|Value\)" /tmp/tmo.log | cut -c1-200 | sort | uniq -c | sort -rn | head -25
stop_x
