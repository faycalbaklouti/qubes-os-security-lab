#!/bin/sh
# usage: run.sh <qemu-system-i386 built with --enable-asan --enable-ubsan> [trace]
# Exit status 0: no error. Non-zero: QEMU reported an error (see its output).
QEMU=$1
TRACE=${2:-$(dirname "$0")/qstub02-acpi.qtest}
export ASAN_OPTIONS=detect_leaks=0:symbolize=1
exec python3 "$(dirname "$0")/qtest-lockstep-sleep.py" "$TRACE" "$QEMU" \
  -display none -machine accel=qtest -m 512M -machine pc -nodefaults \
  -device lsi53c895a,addr=3 \
  -drive file=null-co://,file.read-zeroes=on,if=none,format=raw,readonly=on,id=s0 \
  -device scsi-hd,drive=s0,scsi-id=3
