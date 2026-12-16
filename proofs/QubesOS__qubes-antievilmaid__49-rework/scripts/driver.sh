#!/bin/bash
# Host side driver: driver.sh <stock|pr> <step>
# steps: start | install | collect <tag> | reboot <tag> | run <tag> <script> | stop
set -u
D=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e
V=$1; step=$2
O=$D/out-$V; mkdir -p "$O"
vm() { bash "$D/vm.sh" "$@"; }
case $step in
start)
    cd "$D"
    if [ ! -e "sys-$V.qcow2" ]; then
        podman run --rm -v "$D:$D:Z" -w "$D" localhost/rv3-aemvm:f44 bash -c "
            qemu-img create -q -f qcow2 -b sys0.qcow2 -F qcow2 sys-$V.qcow2 &&
            qemu-img create -q -f qcow2 -b luksroot.qcow2 -F qcow2 luks-$V.qcow2"
        truncate -s 512M "stick1-$V.img"; truncate -s 600M "stick2-$V.img"
    fi
    vm start "$D/sys-$V.qcow2" "$D/stick1-$V.img" "$D/tpm-$V" "$O/console.log" "$D/luks-$V.qcow2" "$D/stick2-$V.img"
    ;;
install)
    vm ssh 'cat > /root/phase-install.sh' < "$D/phase-install.sh"
    vm ssh 'cat > /root/phase-collect.sh' < "$D/phase-collect.sh"
    vm ssh 'cat > /root/fixcmdline.sh' < "$D/fixcmdline.sh"
    vm ssh "nohup bash /root/phase-install.sh $V > /root/install.log 2>&1 &"
    for i in $(seq 360); do
        vm ssh 'grep -q STICK1_UUID= /root/install.log' 2>/dev/null && break
        sleep 10
    done
    vm ssh 'cat /root/install.log' > "$O/install.log"; tail -5 "$O/install.log"
    ;;
collect)
    vm ssh 'bash /root/phase-collect.sh' > "$O/boot-$3.log" 2>&1; cat "$O/boot-$3.log"
    ;;
reboot)
    echo "### reboot $3 at $(date -u +%H:%M:%S)" >> "$O/console.log"
    vm reboot
    ;;
run)
    vm ssh 'bash -s' < "$4" > "$O/$3.log" 2>&1; cat "$O/$3.log"
    ;;
stop)
    vm stop
    ;;
replug)
    python3 "$D/mon.py" "$D/qmp.sock" "drive_add 0 if=none,id=stick,file=$D/stick1-$V.img,format=raw"
    python3 "$D/mon.py" "$D/qmp.sock" "device_add usb-storage,bus=xhci.0,drive=stick,removable=on,serial=STICK1,id=s1dev"
    sleep 5
    ;;
boot)
    # cold boot (power off, start QEMU again with both sticks plugged in) while watching the console
    tag=$3
    vm stop >/dev/null
    echo "### boot $tag at $(date -u +%H:%M:%S)" >> "$O/console.log"
    python3 "$D/bootdrive.py" "$O/console.log" "$D/serial.sock" "$D/qmp.sock" "$O" "$tag" 1500 > "$O/$tag-bootdrive.out" 2>&1 &
    bd=$!
    vm start "$D/sys-$V.qcow2" "$D/stick1-$V.img" "$D/tpm-$V" "$O/console.log" "$D/luks-$V.qcow2" "$D/stick2-$V.img"
    for i in $(seq 120); do kill -0 $bd 2>/dev/null || break; sleep 5; done
    kill $bd 2>/dev/null; cat "$O/$tag-bootdrive.out"
    vm ssh 'bash /root/phase-collect.sh' > "$O/$tag.log" 2>&1; cat "$O/$tag.log"
    ;;
esac
