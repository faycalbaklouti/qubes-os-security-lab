#!/bin/bash
T=/srv/qubes-lab/tracker
cd "$T" || exit 1
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
sec() { echo; echo "################ $*"; }

sec "11399 run.log"
git show 8d7f70736332e801560d76c60da0e96a92df698a:proofs/QubesOS__qubes-core-qrexec__256/run.log
sec "11399 t256.sh"
git show 8d7f70736332e801560d76c60da0e96a92df698a:proofs/QubesOS__qubes-core-qrexec__256/t256.sh

sec "11400 restore-check.txt"
git show 19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d:proofs/QubesOS__qubes-core-admin__empty-payload-set/restore-check.txt
sec "11400 restore-main-fix.txt (lines without traceback frames)"
git show 19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d:proofs/QubesOS__qubes-core-admin__empty-payload-set/restore-main-fix.txt | grep -v -E '^\s+(File |[~^]+|.*\^\^\^|self\.|return |raise |payload|for rule|"admin|\)$|vm\.|dst_vm|rules_del|sys\.exit|app\.clone|ignore_errors|payload_stream)' | head -80
sec "11400 arm-main.txt step 6 (clone), lines without traceback frames"
git show 19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d:proofs/QubesOS__qubes-core-admin__empty-payload-set/arm-main.txt | sed -n '/^--- 6\./,/^--- qubesd journal/p' | grep -v -E '^\s+(File |[~^]+|.*\^\^\^|self\.|return |raise |payload|for rule|"admin|\)$|vm\.|dst_vm|sys\.exit|app\.clone|ignore_errors|payload_stream)'

sec "11401 run-c545.log lines about scrypt-work"
git show 62208869ab45a66dab3aa808c10ffb7f7e4495b7:proofs/QubesOS__qubes-core-admin-client__545/raw/run-c545.log | grep -n -B2 -A6 'scrypt-work' | head -60
sec "11401 published craft545.py sha256"
git show 62208869ab45a66dab3aa808c10ffb7f7e4495b7:proofs/QubesOS__qubes-core-admin-client__545/raw/craft545.py | sha256sum

sec "11404 baremetal-install-keys.log"
git show 779102089275f4e81626813a7795ce6e1fdd11d5:proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/baremetal-install-keys.log | head -40
sec "11404 live-e2e-qubes-release.log (first 60 lines)"
git show 779102089275f4e81626813a7795ce6e1fdd11d5:proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/live-e2e-qubes-release.log | head -60

sec "11405 t5-filesender-before-after.log"
git show b19c7e836d279f8e3d7272b512114522f549c206:proofs/QubesOS__qubes-core-agent-windows__file-sender-symlinks/t5-filesender-before-after.log

P=proofs/QubesOS__qubes-anaconda__no-auto-oemdrv
C=e970615be0032ceb6324c143c15bdce27b775d09
sec "11406 1-before serial log: selected lines with their line numbers"
git show $C:$P/1-before-stock-oemdrv-serial.log | grep -n -a -E 'Kernel command line|usb-storage|Attached SCSI|EXP-U9|anaconda 41|pre-installation|Not asking for VNC|Bootloader|automated|Starting installer' | cut -c1-260
sec "11406 2-control serial log: selected lines"
git show $C:$P/2-control-stock-notoem-serial.log | grep -n -a -E 'Kernel command line|usb-storage|Attached SCSI|EXP-U9|anaconda 41|pre-installation|Not asking for VNC|automated|Starting installer|Text mode provides|custom partitioning|VNC mode instead|Start VNC|Use text mode' | cut -c1-260
sec "11406 oemdrv-e2e.log: how the runs were booted"
git show $C:$P/oemdrv-e2e.log | grep -n -a -i -E 'qemu-system|-kernel|-append|-initrd|mkfs|mcopy|OEMDRV|NOTOEM|truncate|label' | cut -c1-300 | head -40

sec "11403 pt-shipped.log (guest part)"
git show 8c6daa1d58d08155333e09d0f3faf356d856a4a0:proofs/t6-live__stubdom-xen-pt-patch0005/pt-shipped.log | head -75
sec "11403 fix diff"
git show 8c6daa1d58d08155333e09d0f3faf356d856a4a0:proofs/t6-live__stubdom-xen-pt-patch0005/xen_pt-patch0005-fix.diff
