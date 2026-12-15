#!/bin/bash
# One unattended install for QubesOS/qubes-anaconda#42 on a KVM host, then a second boot of the
# installer that records the state of the installed disk. Run from the lab directory:
#   install42.sh <arm> <ISO> [stage-2 image] [disk image of a finished install]
# Both boots use the arguments of the ISO's "OEM installation (with kickstart file)" entry (without
# "quiet", with the console on hvc0). With a stage-2 image, inst.stage2= points the installer at it
# instead of the ISO's own images/install.img; packages still come from the ISO.
# Boot 1: kickstart media/ks-install.img; ends when the installer powers the VM off. Skipped when a
#         disk image of a finished install is given.
# Boot 2: kickstart media/ks-inspect.img, the installed disk behind a qcow2 overlay, and a copy of
#         media/labdata.img (inspect.sh, sample packages), whose /out comes back as <run>/out.
# A VM starts only when the host's capacity check allows; the start lock is held until the new VM shows
# up in that check, so two queued installs never start on one free slot.
set -u
L=$(cd "$(dirname "$0")" && pwd)
arm=$1; iso=$2; stage2=${3:-}; finished=${4:-}
label=$(blkid -o value -s LABEL "$iso")
run=$L/runs42/$arm
mkdir -p "$run"
rm -rf "$run/overlay.qcow2" "$run/data.img" "$run/out" "$run/inspect"
args="inst.repo=hd:LABEL=$label plymouth.ignore-serial-consoles console=hvc0 inst.ks=hd:LABEL=QUBES_OEM"
extra=()
if [ -n "$stage2" ]; then
    args="$args inst.stage2=hd:LABEL=STAGE2"
    extra=(--scsi "$stage2")
fi
boot() {
    local name=$1 dir=$2 timeout=$3; shift 3
    exec 9> "$L/.start.lock"
    flock 9
    until sh lab-capacity.sh 10 >/dev/null && [ "$(df --output=avail -BG "$L" | tail -n 1 | tr -dc 0-9)" -ge 25 ]; do
        echo "$(date -u +%T) waiting for capacity (or 25G free disk) before $name"; sleep 120
    done
    ( sleep 30; flock -u 9 ) &
    python3 "$L/kvmrun.py" --name "$name" --dir "$dir" \
        --xen "$L/boot-$label/xen" --kernel "$L/boot-$label/vmlinuz" --initrd "$L/boot-$label/initrd.img" --iso "$iso" \
        --args "$args" --timeout "$timeout" --mem 8192 "$@"
}
if [ -n "$finished" ]; then
    target=$finished
else
    target=$run/target.qcow2
    rm -rf "$target" "$run/install"
    qemu-img create -q -f qcow2 "$target" 40G
    boot "$arm-install" "$run/install" 5400 --scsi "$L/media/ks-install.img" "${extra[@]}" --nvme "$target" \
        --stop 'Please make a selection from the above' --stop 'Press ENTER to quit' --settle 30
    if ! grep -q '^ended_by=qemu exited 0$' "$run/install/run.info"; then
        echo "INSTALL42-FAILED $arm: the install boot did not end with a power-off"; exit 1
    fi
fi
qemu-img create -q -f qcow2 -b "$target" -F qcow2 "$run/overlay.qcow2"
cp "$L/media/labdata.img" "$run/data.img"
boot "$arm-inspect" "$run/inspect" 1200 --scsi "$L/media/ks-inspect.img" --scsi "$run/data.img:rw" "${extra[@]}" --nvme "$run/overlay.qcow2" \
    --stop 'COLLECT-DONE' --stop 'Please make a selection from the above' --settle 20
e2fsck -fn "$run/data.img" > "$run/data-fsck.txt" 2>&1
debugfs -R "rdump /out $run" "$run/data.img" > /dev/null 2>&1
rm -f "$run/overlay.qcow2" "$run/data.img"
if grep -q '^== end ' "$run/out/collect.log" 2>/dev/null; then
    [ -n "$finished" ] || rm -f "$target"
    ls -la "$run/out"
    echo "INSTALL42-DONE $arm"
else
    echo "INSTALL42-FAILED $arm: no complete collect.log (installed disk kept: $target)"; exit 1
fi
