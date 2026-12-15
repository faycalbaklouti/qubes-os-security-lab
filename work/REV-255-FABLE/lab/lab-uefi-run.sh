#!/bin/bash
# lab-uefi-run.sh: after lab-run.sh, boot this dom0 from the unified images themselves under UEFI firmware
# (LW = work dir on the KVM host). The images are the ones mkuki.sh built in dom0 from each installed package.
set -u
LW=${LW:?}
export LW
D0=$LW/lab/d0.sh
S=$LW/logs/lab-summary.txt
STEPS=$LW/logs/lab-steps.txt
DOM0LOG=$LW/logs/lab-dom0.txt

step() { echo "### $(date -u +%FT%TZ) $*" | tee -a "$STEPS"; }
d0() { echo "### dom0: $*" >> "$DOM0LOG"; $D0 "$@" >> "$DOM0LOG" 2>&1; }
stop() { step "STOP: $*"; echo LAB-UEFI-STOPPED | tee -a "$STEPS"; exit 1; }
must() { d0 "$@" || stop "failed in dom0: $*"; }
arm() { # <name> <second disk 0|1> <expected result> [boot script]
    local got
    step "boot $1 (second disk: $2), expecting $3"
    LAB_BOOT=${4:-lab-boot.sh} bash "$LW/lab/lab-arm.sh" "$1" "$2" > /dev/null 2>&1
    got=$(grep -o -E 'RESULT [A-Z_0-9]+' "$LW/logs/lab-$1.result" | head -1 | cut -d' ' -f2)
    echo "$1 | second disk: $2 | ${4:+UEFI, unified image $(sha256sum "$(readlink -f "$LW/uki/current.efi")" | cut -c1-12)} | expected: $3 | got: ${got:-nothing} | $([ "$got" = "$3" ] && echo as-expected || echo UNEXPECTED)" | tee -a "$S"
    [ "$got" = "$3" ] || stop "$1 was unexpected"
}

step "unified images under UEFI firmware: start kvm_host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
sh /srv/e2e/scripts/lab-capacity.sh 14 | tee -a "$STEPS"
mkdir -p "$LW/uki"
$D0 'xl info' | sed -n 's/^xen_commandline *: *//p' | sed 's/^placeholder *//' > "$LW/uki/xen-options.txt"
$D0 'cat /proc/cmdline' | sed 's/^placeholder *//' > "$LW/uki/dom0-options.txt"
[ -s "$LW/uki/xen-options.txt" ] && [ -s "$LW/uki/dom0-options.txt" ] || stop "no command lines from dom0"
for tag in stock patched; do
    $D0 "cat /root/pr255/uki-$tag/uki.efi" > "$LW/uki/uki-$tag.efi"
    echo "### uki-$tag.efi in dom0 and on the KVM host" >> "$DOM0LOG"
    { $D0 "sha256sum /root/pr255/uki-$tag/uki.efi"; sha256sum "$LW/uki/uki-$tag.efi"; } >> "$DOM0LOG" 2>&1
    [ "$($D0 "sha256sum < /root/pr255/uki-$tag/uki.efi")" = "$(sha256sum < "$LW/uki/uki-$tag.efi")" ] || stop "uki-$tag.efi differs after the copy"
done
ln -sf uki-stock.efi "$LW/uki/current.efi"
arm E1-uefi-uki-stock 1 SECOND_DISK_ROOT lab-boot-uefi.sh
arm M5 0 DOM0_UP
must 'bash /root/pr255/swap.sh patched'
ln -sf uki-patched.efi "$LW/uki/current.efi"
arm E2-uefi-uki-patched 1 DOM0_UP lab-boot-uefi.sh
must 'ls -d /sys/firmware/efi; xl dmesg | grep -E "EFI loader|Bootloader:|Command line:|builtin config" | head -5; bash /root/pr255/qubetest.sh work'
arm M6 0 DOM0_UP
must 'bash /root/pr255/swap.sh stock; rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "stock package restored, rpm -V clean"'
step "unified images under UEFI firmware: done"
echo LAB-UEFI-DONE | tee -a "$STEPS"
