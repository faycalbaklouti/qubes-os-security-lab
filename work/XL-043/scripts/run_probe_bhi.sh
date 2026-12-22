#!/bin/bash
set -euo pipefail

W=/home/ubuntu/xl043-work
K=/srv/qubes-lab/xenlab
BASE="$K/images/xen43.qcow2"
KEY="$K/keys/xenlab_ed25519"
LIB="$W/scripts/libkvm_pass_bhi_ctrl.so"
D="$W/vms/probe-xen43-rel"

SSH_OPTS=(-i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR
    -o BatchMode=yes -o ConnectTimeout=5 -o ServerAliveInterval=15 -o ServerAliveCountMax=4)

cleanup() {
    if [ -f "$D/qemu.pid" ]; then
        pid=$(cat "$D/qemu.pid" 2>/dev/null || true)
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            kill "$pid" 2>/dev/null || true
            for _ in $(seq 1 20); do
                kill -0 "$pid" 2>/dev/null || break
                sleep 0.5
            done
            kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null || true
        fi
    fi
    rm -rf "$D"
}
trap cleanup EXIT

mkdir -p "$D"
PORT=""
for p in $(seq 22450 22499); do
    if [ -z "$(ss -Htln "sport = :$p")" ]; then
        PORT=$p
        break
    fi
done
[ -n "$PORT" ] || { echo "No free port" >&2; exit 1; }

qemu-img create -q -f qcow2 -F qcow2 -b "$BASE" "$D/disk.qcow2"
printf "set xenlab_default=xen-release\nset xenlab_xen_args=''\n" > "$D/xenlab.cfg"
mkfs.vfat -n XENLABCFG -C "$D/cfg.img" 1024 > /dev/null
mcopy -i "$D/cfg.img" "$D/xenlab.cfg" ::xenlab.cfg

LD_PRELOAD="$LIB" qemu-system-x86_64     -name "xl043-probe-xen43-rel,process=xl043-probe-xen43-rel"     -machine q35,accel=kvm,mem-merge=off -global ICH9-LPC.noreboot=true     -cpu host,+invtsc -smp 4 -m 8192 -mem-prealloc     -drive file="$D/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap     -drive file="$D/cfg.img",format=raw,if=virtio,readonly=on     -netdev user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22 -device virtio-net-pci,netdev=n0     -chardev "socket,id=ser0,path=$D/serial.sock,server=on,wait=off,logfile=$D/serial.log"     -serial chardev:ser0 -qmp unix:"$D/qmp.sock",server=on,wait=off     -display none -pidfile "$D/qemu.pid" -daemonize

vm_ssh() {
    ssh "${SSH_OPTS[@]}" -p "$PORT" <email> "$@" < /dev/null
}

wait_new_boot() {
    local old_id=$1
    for i in $(seq 1 180); do
        cur=$(vm_ssh cat /proc/sys/kernel/random/boot_id 2>/dev/null || true)
        if [ -n "$cur" ] && [ "$cur" != "$old_id" ]; then
            echo "$cur"
            return 0
        fi
        sleep 1
    done
    echo "Timed out waiting for reboot" >&2
    return 1
}

init_boot=$(wait_new_boot "")
echo "Initial boot ready: $init_boot"

scp -r "${SSH_OPTS[@]}" -P "$PORT" "$W/scripts/xl043-bhi-probe" "<email>:/opt/xtf/tests/"
scp "${SSH_OPTS[@]}" -P "$PORT" "$W/scripts/probe_kernel_rdmsr.py" "<email>:/root/"

vm_ssh 'set -euo pipefail
python3 /root/probe_kernel_rdmsr.py
make -C /usr/src/xen-4.19.6/xen O=/usr/src/xen-build/release -j4
cp /usr/src/xen-build/release/xen.gz /boot/xen-4.19.6.gz
cp /usr/src/xen-build/release/xen-syms /usr/lib/debug/xen-syms-4.19.6
cp /usr/src/xen-build/release/xen-syms.map /usr/lib/debug/xen-syms-4.19.6.map
make -C /opt/xtf -j4
sync
' > "$W/logs/probe-xen43-rel-build.log" 2>&1
echo "Rebuild complete (saved probe-xen43-rel-build.log)"

prev_boot="$init_boot"
for run in 1 2 3; do
    TAG="probe-xen43-rel-run${run}"
    LOG="$W/logs/$TAG.log"
    ssh -o ServerAliveInterval=5 -o ServerAliveCountMax=2 "${SSH_OPTS[@]}" -p "$PORT" <email> systemctl reboot < /dev/null || true
    new_boot=$(wait_new_boot "$prev_boot")
    prev_boot="$new_boot"

    {
        echo "=== XL-043 $TAG (xen43 release + read-only rdmsrl(MSR_SPEC_CTRL) probe in kernel.c; spec_ctrl.c untouched) ==="
        echo "utc_start=$(date -u +%FT%TZ)"
        echo "host_hostname=$(hostname)"
        echo "host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
        echo "host_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
        echo "dom0_boot_id=$new_boot"
        echo "dom0_uname=$(vm_ssh uname -a)"
        echo "dom0_ksm_run=$(vm_ssh cat /sys/kernel/mm/ksm/run)"
        echo "--- xl info ---"
        vm_ssh xl info
        echo "--- xl dmesg (speculation & banner) ---"
        vm_ssh "xl dmesg | grep -E 'Xen version|Built-in command line|Command line|CPU Vendor|microcode|Speculative mitigation|Hardware hints|Hardware features|Xen settings|Support for HVM|Support for PV|Brought up|BHI|BHB'"
        echo "--- Run xl043-bhi-probe across CPUs 0..3 for HVM64, PVH64, PV64 ---"
        ssh "${SSH_OPTS[@]}" -p "$PORT" <email> bash -s <<'INNER'
set -euo pipefail
for cpu in 0 1 2 3; do
    for mode in hvm64 pvh64 pv64; do
        cfg="/tmp/xl043-probe-${mode}-c${cpu}.cfg"
        name="xl043-probe-${mode}-c${cpu}"
        if [ "$mode" = "hvm64" ]; then
            sed -E "s/^name[[:space:]]*=.*/name=\"${name}\"/" /opt/xtf/tests/xl043-bhi-probe/test-hvm64-xl043-bhi-probe.cfg > "$cfg"
            echo "cpus=\"${cpu}\"" >> "$cfg"
        elif [ "$mode" = "pvh64" ]; then
            cat > "$cfg" <<EOF
name="${name}"
type="pvh"
kernel="/opt/xtf/tests/xl043-bhi-probe/test-hvm64-xl043-bhi-probe"
memory=128
vcpus=1
cpus="${cpu}"
on_reboot="destroy"
on_crash="destroy"
EOF
        else
            sed -E "s/^name[[:space:]]*=.*/name=\"${name}\"/" /opt/xtf/tests/xl043-bhi-probe/test-pv64-xl043-bhi-probe.cfg > "$cfg"
            echo "cpus=\"${cpu}\"" >> "$cfg"
        fi
        rm -f "/var/log/xen/console/guest-${name}.log"
        xl create -F "$cfg" > /dev/null
        sleep 0.15
        echo "=== ${name} ==="
        cat "/var/log/xen/console/guest-${name}.log"
        grep -q "Test result: SUCCESS" "/var/log/xen/console/guest-${name}.log"
        rm -f "$cfg"
    done
done
xl list
INNER
        echo "--- xl dmesg XL043_RDMSR lines ---"
        vm_ssh "xl dmesg | grep 'XL043_RDMSR'"
        vm_ssh xl dmesg > "$W/logs/$TAG-xl-dmesg.log"
        echo "utc_end=$(date -u +%FT%TZ)"
        echo "=== DONE $TAG ==="
    } | tee "$LOG"
done

cp "$D/serial.log" "$W/logs/probe-xen43-rel-serial.log"
