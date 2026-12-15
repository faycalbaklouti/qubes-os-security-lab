#!/bin/bash
# First-boot run for QubesOS/qubes-anaconda#42 on a KVM host:
#   fb42.sh <arm> [stage-2 image]
# Boot 1 is the same unattended install as install42.sh (same kickstart), on a 100 GB disk.
# Boot 2 is the installed system, started by fbfirst.py and left running, with a QMP socket for keyboard
# and pointer input and for screenshots (fbdrive.py). A small disk labeled "labdata" carries fb.sh,
# which records the state after initial setup.
set -u
L=$(cd "$(dirname "$0")" && pwd)
arm=$1; stage2=${2:-}
iso=$L/iso/Qubes-R4.3.2-x86_64.iso
label=$(blkid -o value -s LABEL "$iso")
run=$L/runsfb/$arm
mkdir -p "$run/first"
args="inst.repo=hd:LABEL=$label plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM"
extra=()
if [ -n "$stage2" ]; then
    args="$args inst.stage2=hd:LABEL=STAGE2"
    extra=(--scsi "$stage2")
fi
wait_for_slot() {
    until sh lab-capacity.sh 14 > /dev/null && [ "$(df --output=avail -BG "$L" | tail -n 1 | tr -dc 0-9)" -ge 55 ]; do
        echo "$(date -u +%T) waiting for a lab slot (or 55G free disk) before $1"; sleep 10
    done
}
target=$run/target.qcow2
if [ ! -f "$run/install/run.info" ] || ! grep -q '^ended_by=qemu exited 0$' "$run/install/run.info"; then
    rm -rf "$target" "$run/install"
    qemu-img create -q -f qcow2 "$target" 100G
    wait_for_slot "$arm-install"
    python3 "$L/kvmrun.py" --name "qubes-fb-$arm-install" --dir "$run/install" \
        --xen "$L/boot-$label/xen" --kernel "$L/boot-$label/vmlinuz" --initrd "$L/boot-$label/initrd.img" --iso "$iso" \
        --args "$args" --timeout 5400 --mem 8192 --scsi "$L/media/ks-install.img" "${extra[@]}" --nvme "$target" \
        --stop 'Please make a selection from the above' --stop 'Press ENTER to quit' --settle 30
    if ! grep -q '^ended_by=qemu exited 0$' "$run/install/run.info"; then
        echo "FB42-FAILED $arm: the install boot did not end with a power-off"; exit 1
    fi
fi
exec python3 "$L/fbfirst.py" "$arm"
