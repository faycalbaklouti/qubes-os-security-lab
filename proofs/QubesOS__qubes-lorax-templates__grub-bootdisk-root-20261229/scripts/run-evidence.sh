#!/bin/bash
# Reproduces the before/after runs of the installer GRUB boot-device test.
# Usage: W=<work dir with repo/ and work/> SHIPPED=<BOOTX64.EFI from the ISO> run-evidence.sh
# Needs the unpacked GRUB 2.06-8 RPMs (grub2-tools, grub2-efi-x64-modules,
# grub2-pc-modules from yum.qubes-os.org r4.3 current host fc41) in $G206 and
# the stub libdevmapper (scripts/stub-libdevmapper/) in $STUBLIB, only on a host
# without libdevmapper.so.1.02, see 00-setup.txt.
set -uo pipefail
W=${W:?directory that holds repo/ and work/}
R=$W/repo
G206=$W/work/grub206
STUBLIB=$W/work/lib
SHIPPED=${SHIPPED:?EFI/BOOT/BOOTX64.EFI extracted from Qubes-R4.3.2-x86_64.iso}
E=$W/evidence
export LD_LIBRARY_PATH=$STUBLIB
g206=(GRUB_MKIMAGE=$G206/usr/bin/grub2-mkimage GRUB_SCRIPT_CHECK=$G206/usr/bin/grub2-script-check
      GRUB_EFI_DIR=$G206/usr/lib/grub/x86_64-efi GRUB_PC_DIR=$G206/usr/lib/grub/i386-pc)

run() { # label, then env assignments
    local label=$1; shift
    rm -rf "$W/work/run-$label"
    echo "### $label: $*"
    env "${g206[@]}" WORKDIR=$W/work/run-$label "$@" bash "$R/tests/test-grub-bootdisk-root.sh" 2>&1 | tee "$E/$label.txt"
    echo "exit status: ${PIPESTATUS[0]}" | tee -a "$E/$label.txt"
    mkdir -p "$E/serial-$label"
    sha256sum "$W/work/run-$label/BOOTX64.EFI" "$W/work/run-$label/eltorito.img" | sed "s|$W/work/||" | tee -a "$E/$label.txt"
    cp "$W/work/run-$label"/*.log "$W/work/run-$label"/{efi,bios}.cfg "$E/serial-$label/"
}

# BEFORE: parent commit templates, real shipped BOOTX64.EFI (GRUB 2.06, no regexp).
run before TEMPLATES=$W/work/base-templates/templates BOOTX64_EFI=$SHIPPED
# BEFORE, image rebuilt from the parent efi.tmpl: must equal the shipped image.
run before-rebuilt-efi TEMPLATES=$W/work/base-templates/templates
# AFTER: fix commit templates, BOOTX64.EFI built from efi.tmpl with the 2.06 modules.
run after
# CONTROL: fixed menu with the old image (no regexp built in) must not pass.
run control-old-efi-image BOOTX64_EFI=$SHIPPED
