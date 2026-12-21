#!/bin/bash
# tA-static.sh - checks that start no VM: files, the ORIG harness, helper functions, refusals.
set -u
. "$(dirname "$0")/lib.sh"
stamp "phase A"

echo "### The files under test"
run sha256sum "$NEW" "$F/build/mkimage.sh" "$F/build/provision.sh" "$F/README.md" "$F/ORIG/bin/xenlab"
echo "### The ORIG harness is ORIG/bin/xenlab with two changes: its own run directory, and the kit's lock opened without truncating it"
run diff "$F/ORIG/bin/xenlab" "$OLD"
run bash -n "$NEW"

echo "### image_sum (B5), run verbatim from bin/xenlab on a scratch images/ directory"
T=$F/test/sums
rm -rf "$T"
mkdir -p "$T/images"
ln -s "$K/images/xen44.qcow2" "$T/images/xen44.qcow2"
run bash -c "$(fn image_sum); K=$T; image_sum xen44"
grep '  xen44.qcow2$' "$LOG/image-sha512.txt" > "$T/images/XENLAB.SHA512SUMS"
run bash -c "$(fn image_sum); K=$T; image_sum xen44"
touch -d '2026-12-21 08:00:00 UTC' "$T/images/XENLAB.SHA512SUMS"
run stat -c '%y %n' "$K/images/xen44.qcow2" "$T/images/XENLAB.SHA512SUMS"
run bash -c "$(fn image_sum); K=$T; image_sum xen44"
rm -rf "$T"

echo "### crash_after, serial_tail and booted_again (B4), run verbatim from bin/xenlab on real serial logs"
S=/srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-20261221/verify/serial
CRASH=$S/XEN-LABKIT-flow-final-serial.log
CLEAN=$S/v44r-final-serial.log
RESET=$LOG/serial-kitfix-2-phaseB.log
FR=$F/test/fnrun
rm -rf "$FR"
mkdir -p "$FR/v"
FNS="$(grep '^CRASH_RE=' "$NEW"); RUN=$FR; $(fn boot_offset); $(fn crash_after); $(fn booted_again); $(fn serial_tail)"
run bash -c "$FNS; declare -f boot_offset crash_after booted_again serial_tail | grep -c ."
echo "--- the kit's own dom0 crash check (a crash, the VM halted): crash line at $(tr -d '\r' < "$CRASH" | grep -an 'Hardware Dom0 crashed' | cut -d: -f1) of $(tr -d '\r' < "$CRASH" | wc -l)"
run bash -c "$FNS; crash_after $CRASH 0"
run bash -c "$FNS; serial_tail $CRASH 0 | wc -l; serial_tail $CRASH 0 | tail -n 1"
echo "--- a clean boot"
run bash -c "$FNS; crash_after $CLEAN 0 | wc -c; serial_tail $CLEAN 0 | wc -l"
echo "--- kitfix-2 in phase B: a dom0 crash, then a reset and a second boot"
run bash -c "tr -d '\r' < $RESET | grep -an -E 'Hardware Dom0 crashed|Loading Xen' "
run bash -c "$FNS; crash_after $RESET 0"
run bash -c "$FNS; serial_tail $RESET 0 | wc -l; serial_tail $RESET 0 | grep -an -E 'Hardware Dom0 crashed|Loading Xen'"
echo "--- a Xen panic while booting (kitfix-2 in phase E, XEN_ARGS=dom0_mem=8M,max:8M)"
PANIC=$LOG/serial-kitfix-2-bootpanic.log
run bash -c "$FNS; crash_after $PANIC 0"
run bash -c "$FNS; serial_tail $PANIC 0 | tail -n 7"
cp "$RESET" "$FR/v/serial.log"
answered=$(head -n 1000 "$RESET" | wc -c)
printf 'boot_id=x\nbuild=release\nbooted=x\nserial_size=%s\n' "$answered" > "$FR/v/boot"
echo "--- with a boot record at line 1000 (byte $answered), before the crash and the reset"
run bash -c "$FNS; crash_after $FR/v/serial.log \$(boot_offset v); booted_again v && echo BOOTED-AGAIN"
printf 'boot_id=x\nbuild=release\nbooted=x\nserial_size=%s\n' "$(stat -c %s "$RESET")" > "$FR/v/boot"
echo "--- with a boot record at the end of the log (the second boot answered)"
run bash -c "$FNS; crash_after $FR/v/serial.log \$(boot_offset v) | wc -c; booted_again v || echo NOT-BOOTED-AGAIN; serial_tail $FR/v/serial.log \$(boot_offset v) | wc -l"
rm -f "$FR/v/boot"
echo "--- without a boot record (a VM that the original script started)"
run bash -c "$FNS; boot_offset v; booted_again v || echo NOT-BOOTED-AGAIN; crash_after $FR/v/serial.log \$(boot_offset v)"
rm -rf "$FR"

echo "### B3 before: sudo -u (as the original script uses it) drops the variables"
run bash -c "sudo env XEN_ARGS=dom0_max_vcpus=2 BOOT_TIMEOUT=42 sudo -u ubuntu -H env | grep -c -E '^(XEN_ARGS|BOOT_TIMEOUT)='"
echo "### B3 and N4 after: root's BOOT_TIMEOUT reaches the owner's process and is checked before any VM starts"
run sudo env BOOT_TIMEOUT=30s XENLAB_RUN="$F/run" "$NEW" start kitfix-1 xen44
run sudo env BOOT_TIMEOUT=0 XENLAB_RUN="$F/run" "$NEW" start kitfix-1 xen44
run env BOOT_TIMEOUT=30s "$NEW" start kitfix-1 xen44
run env XENLAB_RUN=relative/run "$NEW" list
echo "### N4 before: the original compares BOOT_TIMEOUT=30s inside an if, so the check errs and the wait has no limit"
run bash -c 'BOOT_TIMEOUT=30s; if [ 5 -ge "$BOOT_TIMEOUT" ]; then echo timeout; else echo "not yet, keep waiting"; fi'

echo "### N3: the disk-space refusal, on a copy with the 10 GB floor raised to 100000 GB"
sed 's/^MIN_FREE_GB=10$/MIN_FREE_GB=100000/' "$NEW" > "$F/test/xenlab-disk"
run grep -n '^MIN_FREE_GB=' "$F/test/xenlab-disk"
run bash "$F/test/xenlab-disk" start kitfix-1 xen44
rm -f "$F/test/xenlab-disk"
run ls "$F/run"

echo "### Usage and list"
run "$NEW"
run "$NEW" list --all
run "$NEW" list --running
run "$NEW" list
run stat -c '%n size=%s mtime=%y' "$K/run/.lock"
