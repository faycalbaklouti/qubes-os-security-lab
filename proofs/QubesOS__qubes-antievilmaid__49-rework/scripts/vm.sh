#!/bin/bash
# Throwaway Fedora 41 KVM VM with a swtpm TPM 2.0 and a USB stick, run inside the rv3-aemvm container.
# usage: vm.sh start <disk.qcow2> <stick.img> <tpmstate-dir> <console.log> | stop | ssh <cmd...>
set -u
D=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e
PORT=22951
SSH="ssh -q -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -i $D/id_vm -p $PORT root@127.0.0.1"
case "$1" in
start)
    disk=$2 stick=$3 tpm=$4 log=$5 luks=${6:-$D/luksroot.qcow2} stick2=${7:-}
    mkdir -p "$tpm"
    podman rm -f rv3-aemvm >/dev/null 2>&1
    podman run -d --name rv3-aemvm --network host --group-add keep-groups --device /dev/kvm -v "$D:$D:Z" -w "$D" localhost/rv3-aemvm:f44 bash -c "
        swtpm socket --tpm2 --tpmstate dir=$tpm --ctrl type=unixio,path=$tpm/swtpm.sock --log file=$tpm/swtpm.log,level=1 &
        sleep 1
        exec qemu-system-x86_64 -enable-kvm -cpu host -m 2048 -smp 2 \
          -drive file=$disk,if=virtio,format=qcow2 \
          -drive file=$luks,if=virtio,format=qcow2 \
          -drive file=$D/seed.iso,media=cdrom \
          -chardev socket,id=chrtpm,path=$tpm/swtpm.sock -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0 \
          -device qemu-xhci,id=xhci -drive if=none,id=stick,file=$stick,format=raw -device usb-storage,bus=xhci.0,drive=stick,removable=on,serial=STICK1,id=s1dev \
          ${stick2:+-drive if=none,id=stick2,file=$stick2,format=raw -device usb-storage,bus=xhci.0,drive=stick2,removable=on,serial=STICK2,id=s2dev} \
          -netdev user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22 -device virtio-net-pci,netdev=n0 \
          -display none -chardev socket,id=ser0,path=$D/serial.sock,server=on,wait=off,logfile=$log,logappend=on -serial chardev:ser0 -monitor unix:$D/qmp.sock,server,nowait
    " >/dev/null
    for i in $(seq 120); do $SSH true 2>/dev/null && { echo "vm up after $((i*5))s"; exit 0; }; sleep 5; done
    echo "vm did not come up"; tail -20 "$log"; exit 1
    ;;
stop)
    $SSH 'systemctl poweroff' 2>/dev/null
    for i in $(seq 30); do podman inspect rv3-aemvm >/dev/null 2>&1 && [ "$(podman inspect -f '{{.State.Running}}' rv3-aemvm)" = true ] || break; sleep 2; done
    podman rm -f rv3-aemvm >/dev/null 2>&1; echo stopped
    ;;
ssh)
    shift; exec $SSH "$@"
    ;;
reboot)
    $SSH 'systemctl reboot' 2>/dev/null
    sleep 15
    for i in $(seq 180); do timeout 20 $SSH true 2>/dev/null && { echo "back after $((15 + i*5))s"; exit 0; }; sleep 5; done
    echo "vm did not come back"; exit 1
    ;;
esac
