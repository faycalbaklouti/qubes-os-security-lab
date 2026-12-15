#!/bin/bash
# usage: gdbcheck.sh <build> <route>: breakpoint on lsi_scsi_exit, print the call path
B=$1 R=$2
U=/srv/lanes/EXP-U47/w
export EXPU47_ROOT=$U
. $U/harness/targets.sh
export QEMU_FUZZ_ARGS="${ARGS[lsi-unplug]} -L $U/bin/$B/pc-bios" QEMU_FUZZ_OBJECTS="${OBJS[lsi-unplug]}" EXPU47_XEN_PLATFORM=1
export ASAN_OPTIONS=detect_leaks=0:handle_abort=1 UBSAN_OPTIONS=halt_on_error=1:suppressions=$U/harness/ubsan.supp
timeout 300 gdb -q -batch -ex 'set pagination off' -ex 'break lsi_scsi_exit' -ex run -ex 'bt 40' -ex 'kill' --args $U/bin/$B/qemu-fuzz-i386 --fuzz-target=generic-fuzz -runs=1 $U/qstub02/qstub02-$R.bin 2>&1 | grep -E "^#|Breakpoint 1,|exited|SUMMARY" | sed -E 's/ \(.*\) at / at /' | cut -c1-150
