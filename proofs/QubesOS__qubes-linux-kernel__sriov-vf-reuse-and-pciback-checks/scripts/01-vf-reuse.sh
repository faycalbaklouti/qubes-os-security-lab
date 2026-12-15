#!/bin/bash
set -u
source /root/sriov-bed/lib.sh
LOG=$L/01-vf-reuse.log
exec > >(tee "$LOG") 2>&1

hdr
echo "=== 01-vf-reuse start ==="

if [ -w /sys/kernel/debug/dynamic_debug/control ]; then
  echo 'module xen_pciback +p' > /sys/kernel/debug/dynamic_debug/control 2>&1 || true
  echo "dynamic_debug enabled for xen_pciback"
fi

qvm-pci unassign tenant-a "$P_VF0" 2>&1 || true
qvm-pci unassign tenant-b "$P_VF0" 2>&1 || true
qvm-pci unassign tenant-a "$P_VF1" 2>&1 || true
qvm-pci unassign tenant-b "$P_VF1" 2>&1 || true

echo "=== assign VF0 to tenant-a with strict reset (no-strict-reset=False) ==="
qvm-pci assign --required tenant-a "$P_VF0"
qvm-pci list tenant-a

M0=$(dmesg_mark)
snap "before-tenant-a-start"

STRICT_OPT=""
if ! start_qube tenant-a; then
  echo "strict reset start failed; retrying with no-strict-reset=True"
  qvm-pci unassign tenant-a "$P_VF0" || true
  qvm-pci assign --required -o no-strict-reset=True tenant-a "$P_VF0"
  STRICT_OPT="-o no-strict-reset=True"
  start_qube tenant-a || { echo "FATAL: tenant-a failed to start"; exit 1; }
fi

echo "=== dmesg after tenant-a start ==="
dmesg_since "$M0"
xen_pci_owners
M1=$(dmesg_mark)

echo "=== mutate VF0 inside tenant-a ==="
qvm-run --no-gui -p -u root tenant-a 'bash -s' <<'G_A' 2>&1
set -u
lspci -nnD | grep -i 82576 || lspci -nnD
modprobe igbvf 2>&1 || true
sleep 1
IF=$(for d in /sys/class/net/*; do [ -L "$d/device/driver" ] && [ "$(basename "$(readlink "$d/device/driver")")" = igbvf ] && basename "$d"; done | head -1)
echo "guest-A igbvf iface: $IF"
[ -n "$IF" ] || { dmesg | grep -iE 'igb|pci|8086' | tail -25; exit 1; }
ethtool -i "$IF" 2>&1 || true
echo "guest-A initial link:"
ip link show "$IF"
ip link set "$IF" down
ip link set "$IF" address 02:41:aa:00:00:01
ip link set "$IF" mtu 4000
ip link set "$IF" up
sleep 1
ip link add link "$IF" name mv1 address 02:41:aa:00:00:11 type macvlan mode private
ip link set mv1 up
ip link add link "$IF" name mv2 address 02:41:aa:00:00:12 type macvlan mode private
ip link set mv2 up
ip link add link "$IF" name v42 type vlan id 42
ip link set v42 up
ip maddr add 33:33:00:00:00:41 dev "$IF"
sleep 1
echo "guest-A links with mv1+mv2+v42:"
ip -o link show
ip maddr show dev "$IF"
G_A

snap "during-tenant-a-with-mv1-mv2-v42"
echo "=== dmesg after tenant-a add mv1+mv2+v42 ==="
dmesg_since "$M1"
M2=$(dmesg_mark)

echo "=== delete mv2 inside tenant-a (exercises E1000_VF_MAC_FILTER_CLR) ==="
qvm-run --no-gui -p -u root tenant-a 'ip link del mv2; sleep 1; ip -o link show; dmesg | grep -i igbvf | tail -20' 2>&1
snap "during-tenant-a-after-del-mv2"
echo "=== dmesg after tenant-a del mv2 ==="
dmesg_since "$M2"
M3=$(dmesg_mark)

echo "=== stop tenant-a ==="
stop_qube tenant-a
snap "after-tenant-a-stopped"
xen_pci_owners
echo "=== dmesg after tenant-a stopped ==="
dmesg_since "$M3"
M4=$(dmesg_mark)

echo "=== reassign VF0 to tenant-b and start tenant-b ==="
qvm-pci unassign tenant-a "$P_VF0"
qvm-pci assign --required $STRICT_OPT tenant-b "$P_VF0"
start_qube tenant-b || { echo "FATAL: tenant-b failed to start"; exit 1; }

snap "after-tenant-b-started-before-config"
echo "=== dmesg after tenant-b start ==="
dmesg_since "$M4"
M5=$(dmesg_mark)

echo "=== inspect VF0 inside tenant-b (before bringing up and after bringing up) ==="
MAC_B=$(qvm-run --no-gui -p -u root tenant-b 'bash -s' <<'G_B' 2>&1 | tee /dev/stderr | awk '/^MAC_B=/{sub(/^MAC_B=/,""); print}' | tail -1
set -u
modprobe igbvf 2>&1 || true
sleep 1
IF=$(for d in /sys/class/net/*; do [ -L "$d/device/driver" ] && [ "$(basename "$(readlink "$d/device/driver")")" = igbvf ] && basename "$d"; done | head -1)
echo "guest-B igbvf iface: $IF"
[ -n "$IF" ] || exit 1
echo "guest-B initial link (before ip link set up):"
ip link show "$IF"
ip link set "$IF" up
sleep 1
echo "guest-B link after ip link set up (check PROMISC absent, MAC, MTU):"
ip link show "$IF"
ip maddr show dev "$IF"
dmesg | grep -i igbvf | tail -15
echo "MAC_B=$(cat /sys/class/net/$IF/address)"
G_B
)
echo "observed MAC_B=$MAC_B"

snap "after-tenant-b-link-up"
echo "=== dmesg after tenant-b link up ==="
dmesg_since "$M5"

echo "=== send live test frames from dom0 PF while tenant-b sniffs (non-promiscuous) ==="
gfr tenant-b sniff 20 B-REUSE > "$L/01-b-sniff.out" 2>&1 &
SNIFF_PID=$!
sleep 4

dfr send "$MAC_B" own CTRL-OWN-MAC
dfr send 02:41:aa:00:00:01 own STALE-A-PRIM
dfr send 02:41:aa:00:00:11 own STALE-A-MV1
dfr send 02:41:aa:00:00:12 own STALE-A-MV2
dfr send ff:ff:ff:ff:ff:ff own STALE-A-VLAN42 42
dfr send ff:ff:ff:ff:ff:ff own CTRL-BCAST-UNTAG

wait "$SNIFF_PID" || true
echo "=== tenant-b sniff output ==="
cat "$L/01-b-sniff.out"

echo "=== stop tenant-b ==="
stop_qube tenant-b
echo "=== 01-vf-reuse done ==="
