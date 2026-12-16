#!/bin/bash
F=/out/crashes/mainwm-default-1-timeout-1e76c346cc9bd4df636b4123ab8f371049af78ea
ID=tmo; . /work/harness/worker-common.sh; set_variant verbose; export U22_BUILD=main U22_WM=1 U22_TRACE=1
start_x
timeout 60 /work/build/mainwm/guid_fuzz -detect_leaks=0 -timeout=50 $F 2>&1 | grep -v "^ErrorHandler\|^  *\(Major\|Minor\|Resource\|Failed\|Current\|Value\)\|^INFO\|cannot lookup\|type=142\|type=127\|type=126" | cut -c1-210 | head -150
stop_x
