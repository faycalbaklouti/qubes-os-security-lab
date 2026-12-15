#!/bin/bash
# usage: run-qtest.sh <bin-variant> <script.qtest> <out-file> <qemu args...>
# Replays a qtest script on bin/<bin-variant>/qemu-system-i386 (ASan/UBSan, qtest accelerator,
# no fuzzer) with qtest-replay.py, cores 0-7. Exit status: see qtest-replay.py.
set -u
V=$1 S=$2 O=$3; shift 3
D=/srv/qubes-lab/runs/completion-20261212/EXP-U20
case "$V" in master-*) PCB=$D/build-master/pc-bios;; *) PCB=$D/build-${V%%-*}/pc-bios;; esac
export ASAN_OPTIONS=detect_leaks=0:symbolize=1:abort_on_error=0:handle_abort=1
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1:suppressions=$D/ubsan.supp
{
  echo "# host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
  echo "# binary=bin/$V/qemu-system-i386 sha256=$(sha256sum "$D/bin/$V/qemu-system-i386" | cut -c1-64) version=$(ASAN_OPTIONS=detect_leaks=0 "$D/bin/$V/qemu-system-i386" --version 2>/dev/null | head -1)"
  echo "# UBSAN_OPTIONS=$UBSAN_OPTIONS (ubsan.supp: $(tr '\n' ' ' < $D/ubsan.supp))"
  echo "# script=$(basename "$S") sha256=$(sha256sum "$S" | cut -c1-64)"
  echo "# qemu args: -display none -machine accel=qtest -m 512M $* -L <pc-bios of the tree>"
} > "$O"
taskset -c 0-7 timeout 600 python3 "$D/finding-02-work/qtest-replay.py" --timeout 20 --gdb "$S" \
  "$D/bin/$V/qemu-system-i386" -display none -machine accel=qtest -m 512M "$@" -L "$PCB" >> "$O" 2>&1
rc=$?
echo "# exit status $rc" >> "$O"
exit $rc
