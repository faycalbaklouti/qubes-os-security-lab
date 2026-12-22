#!/bin/bash
set -euo pipefail

TAG=${1:?usage: run_one_unmod_bhi.sh <tag> <release|debug>}
BUILD=${2:-release}

W=/home/ubuntu/xl043-work
K=/srv/qubes-lab/xenlab
BASE="$K/images/xen43.qcow2"
KEY="$K/keys/xenlab_ed25519"
D="$W/vms/$TAG"
LOG="$W/logs/$TAG.log"
LIB="$W/scripts/libkvm_pass_bhi_ctrl.so"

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
printf "set xenlab_default=xen-%s\nset xenlab_xen_args=''\n" "$BUILD" > "$D/xenlab.cfg"
mkfs.vfat -n XENLABCFG -C "$D/cfg.img" 1024 > /dev/null
mcopy -i "$D/cfg.img" "$D/xenlab.cfg" ::xenlab.cfg

exec > >(tee "$LOG") 2>&1
echo "=== XL-043 $TAG (xen43 $BUILD, unmodified) ==="
echo "utc_start=$(date -u +%FT%TZ)"
echo "host_hostname=$(hostname)"
echo "host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "host_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
echo "base_image=$BASE"
echo "base_sha512=$(grep ' xen43.qcow2$' "$K/images/XENLAB.SHA512SUMS" || true)"
echo "port=$PORT"

LD_PRELOAD="$LIB" qemu-system-x86_64 \
    -name "xl043-$TAG,process=xl043-$TAG" \
    -machine q35,accel=kvm,mem-merge=off -global ICH9-LPC.noreboot=true \
    -cpu host,+invtsc -smp 4 -m 8192 -mem-prealloc \
    -drive file="$D/disk.qcow2",format=qcow2,if=virtio,cache=unsafe,discard=unmap \
    -drive file="$D/cfg.img",format=raw,if=virtio,readonly=on \
    -netdev user,id=n0,hostfwd=tcp:127.0.0.1:$PORT-:22 -device virtio-net-pci,netdev=n0 \
    -chardev "socket,id=ser0,path=$D/serial.sock,server=on,wait=off,logfile=$D/serial.log" \
    -serial chardev:ser0 -qmp unix:"$D/qmp.sock",server=on,wait=off \
    -display none -pidfile "$D/qemu.pid" -daemonize

vm_ssh() {
    ssh "${SSH_OPTS[@]}" -p "$PORT" <email> "$@" < /dev/null
}

echo "Waiting for ssh on port $PORT..."
for i in $(seq 1 120); do
    if vm_ssh true 2>/dev/null; then
        echo "ssh_ready_sec=$i"
        break
    fi
    sleep 1
done
vm_ssh true

echo "--- dom0 metadata ---"
echo "dom0_boot_id=$(vm_ssh cat /proc/sys/kernel/random/boot_id)"
echo "dom0_uname=$(vm_ssh uname -a)"
echo "dom0_ksm_run=$(vm_ssh cat /sys/kernel/mm/ksm/run)"

echo "--- xl info ---"
vm_ssh xl info

echo "--- xl dmesg (speculation & banner) ---"
vm_ssh "xl dmesg | grep -E 'Xen version|Built-in command line|Command line|CPU Vendor|microcode|Speculative mitigation|Hardware hints|Hardware features|Xen settings|Support for HVM|Support for PV|Brought up|Parked|BHI|BHB'"

vm_ssh xl dmesg > "$W/logs/$TAG-xl-dmesg.log"
vm_ssh xen-cpuid -v > "$W/logs/$TAG-xen-cpuid.log"

SYMS_FILE="/usr/lib/debug/xen-syms-4.19.6"
[ "$BUILD" = "debug" ] && SYMS_FILE="/usr/lib/debug/xen-syms-4.19.6~debug"

echo "--- extract xen-syms addresses and struct cpu_info offsets ($SYMS_FILE) ---"
ssh "${SSH_OPTS[@]}" -p "$PORT" <email> python3 - "$SYMS_FILE" <<'PY' | tee "$D/syms.json"
import json, re, subprocess, sys
syms_file = sys.argv[1]
def g(expr):
    return subprocess.check_output(['gdb', '-batch', syms_file, '-ex', expr], text=True).strip()
info = {'syms_file': syms_file, 'nr_cpus': 4, 'STACK_SIZE': 32768}
nm_out = subprocess.check_output(['nm', syms_file], text=True)
nm_map = {}
for line in nm_out.splitlines():
    parts = line.split()
    if len(parts) >= 3:
        nm_map[parts[2]] = '0x' + parts[0]
for sym in ['default_xen_spec_ctrl', 'default_scf', 'stack_base']:
    if sym in nm_map:
        info[sym] = nm_map[sym]
    else:
        out = g(f'p/x &{sym}')
        m = re.search(r'(0x[0-9a-fA-F]+)', out)
        if not m:
            raise RuntimeError(f'symbol {sym} not found: {out!r}')
        info[sym] = m.group(1)
out_sz = g('p/u sizeof(struct cpu_info)')
info['sizeof_cpu_info'] = int(re.search(r'=\s*(\d+)', out_sz).group(1))
for fld in ['processor_id', 'xen_spec_ctrl', 'shadow_spec_ctrl', 'last_spec_ctrl', 'scf']:
    out = g(f'p/u (unsigned long)&((struct cpu_info *)0)->{fld}')
    info['off_' + fld] = int(re.search(r'=\s*(\d+)', out).group(1))
print(json.dumps(info, indent=2))
PY

echo "--- QMP read BEFORE pinned guest runs ---"
python3 "$W/scripts/qmp_read_xen_spec_ctrl.py" "$D/qmp.sock" "$D/syms.json"

echo "--- Normal-use XTF guests pinned to CPU 0 and CPU 1 (HVM64, PVH64, PV64) ---"
ssh "${SSH_OPTS[@]}" -p "$PORT" <email> bash -s <<'INNER'
set -euo pipefail
cd /opt/xtf
for cpu in 0 1; do
    for mode in hvm64 pvh64 pv64; do
        cfg="/tmp/xl043-${mode}-cpu${cpu}.cfg"
        name="xl043-ex-${mode}-c${cpu}"
        if [ "$mode" = "hvm64" ]; then
            sed -E "s/^name[[:space:]]*=.*/name=\"${name}\"/" /opt/xtf/tests/example/test-hvm64-example.cfg > "$cfg"
            echo "cpus=\"${cpu}\"" >> "$cfg"
        elif [ "$mode" = "pvh64" ]; then
            cat > "$cfg" <<EOF
name="${name}"
type="pvh"
kernel="/opt/xtf/tests/example/test-hvm64-example"
memory=128
vcpus=1
cpus="${cpu}"
on_reboot="destroy"
on_crash="destroy"
EOF
        else
            sed -E "s/^name[[:space:]]*=.*/name=\"${name}\"/" /opt/xtf/tests/example/test-pv64-example.cfg > "$cfg"
            echo "cpus=\"${cpu}\"" >> "$cfg"
        fi
        rm -f "/var/log/xen/console/guest-${name}.log"
        xl create -F "$cfg"
        sleep 0.2
        echo "=== ${name} ==="
        cat "/var/log/xen/console/guest-${name}.log"
        grep -q "Test result: SUCCESS" "/var/log/xen/console/guest-${name}.log"
        rm -f "$cfg"
    done
done
xl list
INNER

echo "--- QMP read AFTER pinned HVM64/PVH64/PV64 guest runs ---"
python3 "$W/scripts/qmp_read_xen_spec_ctrl.py" "$D/qmp.sock" "$D/syms.json"

cp "$D/serial.log" "$W/logs/$TAG-serial.log"
echo "utc_end=$(date -u +%FT%TZ)"
echo "=== DONE $TAG ==="
