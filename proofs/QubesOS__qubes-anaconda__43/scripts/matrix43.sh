#!/bin/bash
# Boots for QubesOS/qubes-anaconda#43 on a KVM host. Run from the lab directory:
#   matrix43.sh [run name ...]      (no argument: all runs, one after another)
# Every run boots the R4.3.2 ISO's Xen and installer kernel with the arguments of the ISO's
# "Install Qubes OS R4.3.2" entry (without "quiet", with the console on hvc0 so that it reaches the
# serial log), plus what the run adds. initrd: stock = the ISO's, main / pr43 = the ISO's with the two
# hook scripts of that build's anaconda-dracut RPM appended (boot/initrd.sha256).
set -u
L=$(cd "$(dirname "$0")" && pwd)
ISO=$L/iso/Qubes-R4.3.2-x86_64.iso
BASE="inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0"
STARTED='anaconda [0-9.]+-[0-9]+\.fc41 for Qubes OS R4\.3 started\.'
OEMDRV=$L/media/stick-oemdrv.img; NOTOEM=$L/media/stick-notoem.img; QOEM=$L/media/stick-qubesoem.img

declare -A INITRD ARGS STICKS STOP
add() { ORDER+=("$1"); INITRD[$1]=$2; ARGS[$1]=$3; STICKS[$1]=$4; STOP[$1]=${5:-$STARTED}; }
ORDER=()
add default-stock           stock "" "$OEMDRV"
add default-main            main  "" "$OEMDRV"
add default-pr43            pr43  "" "$OEMDRV"
add control-notoem-stock    stock "" "$NOTOEM"
add nostick-pr43            pr43  "" ""
add ks-only-main            main  "inst.ks=hd:LABEL=OEMDRV:/ks.cfg" "$OEMDRV"
add ks-only-pr43            pr43  "inst.ks=hd:LABEL=OEMDRV:/ks.cfg" "$OEMDRV"
add dd-only-main            main  "inst.dd=hd:LABEL=OEMDRV" "$OEMDRV"
add dd-only-pr43            pr43  "inst.dd=hd:LABEL=OEMDRV" "$OEMDRV"
add dd-menu-main            main  "inst.dd" "$OEMDRV" 'Driver disk device selection'
add dd-menu-pr43            pr43  "inst.dd" "$OEMDRV" 'Driver disk device selection'
add qubes-oem-main          main  "inst.ks=hd:LABEL=QUBES_OEM" "$QOEM $OEMDRV"
add qubes-oem-pr43          pr43  "inst.ks=hd:LABEL=QUBES_OEM" "$QOEM $OEMDRV"
add menu-default-stock      stock "rd.live.check quiet" "$OEMDRV"
add menu-default-pr43       pr43  "rd.live.check quiet" "$OEMDRV"

[ $# -gt 0 ] && ORDER=("$@")
for run in "${ORDER[@]}"; do
    case ${INITRD[$run]} in stock) initrd=$L/boot/initrd.img ;; *) initrd=$L/boot/initrd-${INITRD[$run]}.img ;; esac
    usb=(); for s in ${STICKS[$run]}; do usb+=(--usb "$s"); done
    timeout=480; case $run in menu-default-*) timeout=1500 ;; esac
    until sh lab-capacity.sh 8 >/dev/null; do echo "$(date -u +%T) waiting for capacity before $run"; sleep 120; done
    python3 "$L/kvmrun.py" --name "$run" --dir "$L/runs43/$run" \
        --xen "$L/boot/xen" --kernel "$L/boot/vmlinuz" --initrd "$initrd" --iso "$ISO" \
        --args "$BASE${ARGS[$run]:+ ${ARGS[$run]}}" "${usb[@]}" \
        --stop "${STOP[$run]}" --settle 45 --timeout $timeout
done
echo MATRIX43-DONE
