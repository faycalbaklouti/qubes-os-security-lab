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

echo "### boot_crash and serial_tail (B4), run verbatim from bin/xenlab on serial logs of the kit's own checks"
S=/srv/qubes-lab/runs/completion-20261212/XEN-LABKIT-20261221/verify/serial
CRASH=$S/XEN-LABKIT-flow-final-serial.log
CLEAN=$S/v44r-final-serial.log
RE=$(grep '^CRASH_RE=' "$NEW")
echo "crash log: $CRASH ($(tr -d '\r' < "$CRASH" | wc -l) lines, crash line at $(tr -d '\r' < "$CRASH" | grep -an 'Hardware Dom0 crashed' | cut -d: -f1))"
run bash -c "$RE; $(fn boot_crash); boot_crash $CRASH"
run bash -c "$RE; $(fn serial_tail); serial_tail $CRASH | wc -l"
run bash -c "$RE; $(fn serial_tail); serial_tail $CRASH | sed -n '1p;\$p'"
run bash -c "$RE; $(fn boot_crash); boot_crash $CLEAN | wc -c"
run bash -c "$RE; $(fn serial_tail); serial_tail $CLEAN | wc -l"
echo "--- a crash followed by a second boot: the crash belongs to the earlier boot"
cat "$CRASH" "$CLEAN" > "$F/test/two-boots.log"
run bash -c "$RE; $(fn boot_crash); boot_crash $F/test/two-boots.log | wc -c"
run bash -c "$RE; $(fn serial_tail); diff <(serial_tail $F/test/two-boots.log) <(tr -d '\r' < $CLEAN | tail -n 120) && echo SAME-AS-LAST-120-OF-THE-SECOND-BOOT"
rm -f "$F/test/two-boots.log"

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
