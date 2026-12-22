#!/bin/bash
set -euo pipefail

BDF=0000:00:05.0
XTF_HVM=/opt/xtf/tests/xl044-iomem/test-hvm64-xl044-iomem
XTF_PV=/opt/xtf/tests/xl044-iomem/test-pv64-xl044-iomem
CTL=/root/xl044/xl044-ctl

cleanup_guests() {
    for g in xl044-ctrl xl044-g1 xl044-g2 xl044-stub xl044-g1f xl044-g2f; do
        xl destroy "$g" 2>/dev/null || true
    done
}
trap cleanup_guests EXIT

wait_ready() {
    local name=$1
    local qlog="/var/log/xen/qemu-dm-${name}.log"
    local clog="/var/log/xen/console/guest-${name}.log"
    local gpa=""
    for _ in $(seq 1 50); do
        for f in "$clog" "$qlog"; do
            if [ -f "$f" ]; then
                gpa=$(grep -o 'XL044_READY ctl_gpa=0x[0-9a-fA-F]*' "$f" 2>/dev/null | tail -n 1 | sed 's/.*ctl_gpa=//')
                [ -n "$gpa" ] && { echo "$gpa"; return 0; }
            fi
        done
        sleep 0.2
    done
    echo "FAILED waiting for XL044_READY of $name" >&2
    return 1
}

dump_dom_iomem() {
    local domid=$1 label=$2
    xl dmesg -c > /dev/null
    xl debug-keys q
    sleep 0.2
    echo "[$label: xl debug-keys q for domain $domid]"
    xl dmesg | awk -v pat="General information for domain ${domid}:" '
        index($0, pat) { flag=1 }
        flag { print }
        flag && /VCPU information and callbacks/ { exit }
    '
}

make_hvm_cfg() {
    local cfg=$1 name=$2 pci_arg=$3 dm_override=$4
    cat > "$cfg" <<EOF
name = "$name"
type = "hvm"
vcpus = 1
memory = 128
firmware_override = "$XTF_HVM"
device_model_version = "qemu-xen"
on_reboot = "destroy"
EOF
    if [ -n "$pci_arg" ]; then
        echo "pci = [ '$pci_arg' ]" >> "$cfg"
    fi
    if [ -n "$dm_override" ]; then
        echo "device_model_override = \"$dm_override\"" >> "$cfg"
    fi
}

make_pv_cfg() {
    local cfg=$1 name=$2
    cat > "$cfg" <<EOF
name = "$name"
type = "pv"
vcpus = 1
memory = 64
kernel = "$XTF_PV"
on_reboot = "destroy"
EOF
}

echo "=== DOM0_BOOT_ID_AND_KSM ==="
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run)"
echo "=== XL_INFO ==="
xl info
echo "=== XEN_BOOT_BANNER ==="
xl dmesg | grep -E 'Built-in command line|Xen version|build-id|Command line:|Intel VT-d' | head -n 20

xl pci-assignable-list | grep -q "$BDF" || xl pci-assignable-add "$BDF"
echo "=== HOST_BAR0_RESOURCE ==="
cat /sys/bus/pci/devices/$BDF/resource | head -n 1

echo ""
echo "================================================================"
echo "CASE 1: NORMAL-USE CONTROL (stock QEMU, clean xl pci-detach)"
echo "================================================================"
rm -f /var/log/xen/console/guest-xl044-ctrl.log /var/log/xen/qemu-dm-xl044-ctrl.log
xl dmesg -c > /dev/null
make_hvm_cfg /root/xl044/ctrl.cfg xl044-ctrl "$BDF" ""
xl create /root/xl044/ctrl.cfg
DOM_CTRL=$(xl domid xl044-ctrl)
GPA_CTRL=$(wait_ready xl044-ctrl)
echo "ctrl domid=$DOM_CTRL ctl_gpa=$GPA_CTRL"
$CTL "$DOM_CTRL" "$GPA_CTRL" probe 0xf0000000
$CTL "$DOM_CTRL" "$GPA_CTRL" write 0x11223344
xl pci-list xl044-ctrl

xl pci-detach xl044-ctrl "$BDF" &
DET_PID=$!
$CTL "$DOM_CTRL" "$GPA_CTRL" eject
wait "$DET_PID"
echo "xl pci-detach exit=$?"
xl pci-list xl044-ctrl || true
echo "[ctrl read old BAR0 after normal detach]"
$CTL "$DOM_CTRL" "$GPA_CTRL" read
echo "[ctrl xl dmesg memory_map lines]"
xl dmesg | grep -E 'memory_map:' || true
$CTL "$DOM_CTRL" "$GPA_CTRL" exit || true
xl destroy xl044-ctrl 2>/dev/null || true

echo ""
echo "================================================================"
echo "CASE 2: V-001C-03 (DM skips memory_mapping(add=0) at unplug + stubdom delayed unmap + cross-domain)"
echo "================================================================"
rm -f /tmp/xl044-dm.log /var/log/xen/console/guest-xl044-g1.log /var/log/xen/qemu-dm-xl044-g1.log \
      /var/log/xen/console/guest-xl044-g2.log /var/log/xen/qemu-dm-xl044-g2.log \
      /var/log/xen/console/guest-xl044-stub.log
xl dmesg -c > /dev/null
make_hvm_cfg /root/xl044/g1.cfg xl044-g1 "$BDF" "/root/xl044/qemu-skip-unmap.sh"
xl create /root/xl044/g1.cfg
DOM_G1=$(xl domid xl044-g1)
GPA_G1=$(wait_ready xl044-g1)
echo "g1 domid=$DOM_G1 ctl_gpa=$GPA_G1"
$CTL "$DOM_G1" "$GPA_G1" probe 0xf0000000
$CTL "$DOM_G1" "$GPA_G1" write 0x12345678
xl pci-list xl044-g1
MAP_LOG_G1=$(xl dmesg | grep -E 'memory_map:' || true)
dump_dom_iomem "$DOM_G1" "before xl pci-detach"

xl dmesg -c > /dev/null
xl pci-detach xl044-g1 "$BDF" &
DET_PID=$!
$CTL "$DOM_G1" "$GPA_G1" eject
wait "$DET_PID"
echo "xl pci-detach exit=$?"
xl pci-list xl044-g1 || true
DETACH_LOG_G1=$(xl dmesg | grep -E 'memory_map:' || true)
echo "[g1 DM interposer log]"
cat /tmp/xl044-dm.log || true
echo "[g1 xl dmesg memory_map lines across map + detach]"
printf '%s\n' "$MAP_LOG_G1"
[ -n "$DETACH_LOG_G1" ] && printf '%s\n' "$DETACH_LOG_G1" || echo "(no memory_map:remove lines during detach)"
dump_dom_iomem "$DOM_G1" "after xl pci-detach"

echo "[g1 read old BAR0 immediately after xl pci-detach]"
$CTL "$DOM_G1" "$GPA_G1" read

echo "[PV64 stubdomain (XSM_DM_PRIV target=g1, iomem_caps revoked) attempts delayed memory_mapping(add=0)]"
make_pv_cfg /root/xl044/stub.cfg xl044-stub
xl create /root/xl044/stub.cfg
DOM_STUB=$(xl domid xl044-stub)
GPA_STUB=$(wait_ready xl044-stub)
$CTL set-target "$DOM_STUB" "$DOM_G1"
$CTL "$DOM_STUB" "$GPA_STUB" stub-unmap "$DOM_G1"
$CTL "$DOM_STUB" "$GPA_STUB" exit || true
xl destroy xl044-stub 2>/dev/null || true

echo "[attaching detached $BDF to second HVM domain xl044-g2 (stock QEMU)]"
xl dmesg -c > /dev/null
make_hvm_cfg /root/xl044/g2.cfg xl044-g2 "$BDF" ""
xl create /root/xl044/g2.cfg
DOM_G2=$(xl domid xl044-g2)
GPA_G2=$(wait_ready xl044-g2)
echo "g2 domid=$DOM_G2 ctl_gpa=$GPA_G2"
$CTL "$DOM_G2" "$GPA_G2" probe 0xf0000000
echo "[g2 (current owner) writes 0x5a5a1234 -> live becomes ~0x5a5a1234 = 0xa5a5edcb]"
$CTL "$DOM_G2" "$GPA_G2" write 0x5a5a1234
echo "[g1 (detached domain) reads old BAR0 -> reads g2's register state]"
$CTL "$DOM_G1" "$GPA_G1" read
echo "[g1 (detached domain) writes 0x0badc0de to old BAR0 -> live becomes ~0x0badc0de = 0xf4523f21]"
$CTL "$DOM_G1" "$GPA_G1" write 0x0badc0de
echo "[g2 (current owner) reads BAR0 -> sees g1's write]"
$CTL "$DOM_G2" "$GPA_G2" read
echo "[xl dmesg memory_map lines for g2]"
xl dmesg | grep -E 'memory_map:' || true

$CTL "$DOM_G2" "$GPA_G2" exit || true
xl destroy xl044-g2 2>/dev/null || true

echo "[dom0 memory_mapping(add=0) check on g1 after g1 iomem_caps revocation]"
$CTL dom0-unmap "$DOM_G1"
echo "[g1 read old BAR0 after dom0-unmap attempt]"
$CTL "$DOM_G1" "$GPA_G1" read

$CTL "$DOM_G1" "$GPA_G1" exit || true
xl destroy xl044-g1 2>/dev/null || true

echo ""
echo "================================================================"
echo "CASE 3: UNMODIFIED STOCK QEMU + xl pci-detach -f (guest ignores ACPI eject)"
echo "================================================================"
rm -f /var/log/xen/console/guest-xl044-g1f.log /var/log/xen/qemu-dm-xl044-g1f.log \
      /var/log/xen/console/guest-xl044-g2f.log /var/log/xen/qemu-dm-xl044-g2f.log
xl dmesg -c > /dev/null
make_hvm_cfg /root/xl044/g1f.cfg xl044-g1f "$BDF" ""
xl create /root/xl044/g1f.cfg
DOM_G1F=$(xl domid xl044-g1f)
GPA_G1F=$(wait_ready xl044-g1f)
echo "g1f domid=$DOM_G1F ctl_gpa=$GPA_G1F"
$CTL "$DOM_G1F" "$GPA_G1F" probe 0xf0000000
$CTL "$DOM_G1F" "$GPA_G1F" write 0x11112222
echo "[running xl pci-detach -f xl044-g1f $BDF]"
xl pci-detach -f xl044-g1f "$BDF" 2>&1 || true
xl pci-list xl044-g1f || true
echo "[g1f read old BAR0 after forced detach]"
$CTL "$DOM_G1F" "$GPA_G1F" read
make_hvm_cfg /root/xl044/g2f.cfg xl044-g2f "$BDF" ""
xl create /root/xl044/g2f.cfg
DOM_G2F=$(xl domid xl044-g2f)
GPA_G2F=$(wait_ready xl044-g2f)
$CTL "$DOM_G2F" "$GPA_G2F" probe 0xf0000000
$CTL "$DOM_G2F" "$GPA_G2F" write 0x33445566
echo "[g1f (detached) reads old BAR0 while g2f owns device]"
$CTL "$DOM_G1F" "$GPA_G1F" read
echo "[g1f (detached) writes 0x778899aa to old BAR0]"
$CTL "$DOM_G1F" "$GPA_G1F" write 0x778899aa
echo "[g2f (current owner) reads BAR0]"
$CTL "$DOM_G2F" "$GPA_G2F" read
echo "[xl dmesg memory_map lines for g1f and g2f]"
xl dmesg | grep -E 'memory_map:' || true
$CTL "$DOM_G2F" "$GPA_G2F" exit || true
xl destroy xl044-g2f 2>/dev/null || true
$CTL "$DOM_G1F" "$GPA_G1F" exit || true
xl destroy xl044-g1f 2>/dev/null || true

echo ""
echo "=== NORMAL-USE XTF CHECKS ==="
cd /opt/xtf && ./xtf-runner --results-mode=logfile test-hvm64-example test-pv64-example
