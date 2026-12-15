#!/bin/bash
set -u
source /root/sriov-bed/lib.sh

LOG2=$L/02-spoof-and-policy.log
LOG3=$L/03-pciback-config-reset.log

PFIF=$(pfif)
MAC_PF=$(cat "/sys/class/net/$PFIF/address")

reset_sriov_pf() {
  for d in "$VF0" "$VF1"; do
    if [ -L "/sys/bus/pci/devices/$d/driver" ]; then
      echo "$d" > "/sys/bus/pci/devices/$d/driver/unbind" 2>&1 || true
    fi
    echo "$d" > /sys/bus/pci/drivers/pciback/remove_slot 2>&1 || true
  done
  echo 0 > "/sys/bus/pci/devices/$PF/sriov_numvfs"
  sleep 1
  echo 0 > "/sys/bus/pci/devices/$PF/sriov_drivers_autoprobe" 2>/dev/null || true
  echo 2 > "/sys/bus/pci/devices/$PF/sriov_numvfs"
  sleep 1
  local pnow
  pnow=$(pfif)
  ip link set "$pnow" up
  ip addr replace 192.0.2.1/24 dev "$pnow" 2>/dev/null || true
}

{
  hdr
  echo "=== 02-spoof-and-policy start (tenant-a=HVM/VF0, tenant-b=PV/VF1) ==="
  if [ -w /sys/kernel/debug/dynamic_debug/control ]; then
    echo 'module xen_pciback -p' > /sys/kernel/debug/dynamic_debug/control 2>&1 || true
  fi
  echo "PF iface=$PFIF MAC_PF=$MAC_PF"
  echo "=== PHASE 2A: Default PF policy (no ip link set vf policy) ==="
  MAC_A=$(qvm-run --no-gui -p -u root tenant-a 'IF=$(for d in /sys/class/net/*; do [ -L "$d/device/driver" ] && [ "$(basename "$(readlink "$d/device/driver")")" = igbvf ] && basename "$d"; done | head -1); ip link set "$IF" up; sleep 1; cat /sys/class/net/$IF/address' 2>&1 | tail -1)
  MAC_B=$(qvm-run --no-gui -p -u root tenant-b 'IF=$(for d in /sys/class/net/*; do [ -L "$d/device/driver" ] && [ "$(basename "$(readlink "$d/device/driver")")" = igbvf ] && basename "$d"; done | head -1); ip link set "$IF" up; sleep 1; cat /sys/class/net/$IF/address' 2>&1 | tail -1)
  echo "MAC_A=$MAC_A  MAC_B=$MAC_B  MAC_PF=$MAC_PF"
  snap "phase2a-both-up"
  xen_pci_owners

  echo "=== 2A.1: Baseline unicast from tenant-b to PF (before hijack) ==="
  dfr sniff 12 PF-BEFORE > "$L/02-pf-before.out" 2>&1 &
  P1=$!
  sleep 3
  gfr tenant-b send "$MAC_PF" own TO-PF-BEFORE
  wait "$P1" || true
  cat "$L/02-pf-before.out"

  echo "=== 2A.2: tenant-a registers macvlan with sibling MAC_B ($MAC_B) ==="
  M1=$(dmesg_mark)
  qvm-run --no-gui -p -u root tenant-a "sysctl -qw net.ipv6.conf.all.disable_ipv6=1; IF=\$(for d in /sys/class/net/*; do [ -L \"\$d/device/driver\" ] && [ \"\$(basename \"\$(readlink \"\$d/device/driver\")\")\" = igbvf ] && basename \"\$d\"; done | head -1); ip link add link \$IF name hjb address $MAC_B type macvlan mode private && ip link set hjb up; sleep 1" 2>&1
  snap "phase2a-after-a-adds-mac-b"
  dmesg_since "$M1"

  gfr tenant-a sniff 14 A-SNIFF-TO-B > "$L/02-a-to-b.out" 2>&1 &
  PA=$!
  gfr tenant-b sniff 14 B-SNIFF-TO-B > "$L/02-b-to-b.out" 2>&1 &
  PB=$!
  sleep 4
  dfr send "$MAC_B" own UNICAST-TO-B
  wait "$PA" "$PB" || true
  cat "$L/02-a-to-b.out"
  cat "$L/02-b-to-b.out"

  echo "=== 2A.3: tenant-a registers macvlan with PF own MAC_PF ($MAC_PF) ==="
  M2=$(dmesg_mark)
  qvm-run --no-gui -p -u root tenant-a "IF=\$(for d in /sys/class/net/*; do [ -L \"\$d/device/driver\" ] && [ \"\$(basename \"\$(readlink \"\$d/device/driver\")\")\" = igbvf ] && basename \"\$d\"; done | head -1); ip link add link \$IF name hjpf address $MAC_PF type macvlan mode private && ip link set hjpf up; sleep 1" 2>&1
  snap "phase2a-after-a-adds-mac-pf"
  dmesg_since "$M2"

  dfr sniff 14 PF-AFTER > "$L/02-pf-after.out" 2>&1 &
  PPF=$!
  gfr tenant-a sniff 14 A-SNIFF-TO-PF > "$L/02-a-to-pf.out" 2>&1 &
  PA2=$!
  sleep 4
  gfr tenant-b send "$MAC_PF" own TO-PF-AFTER
  wait "$PPF" "$PA2" || true
  cat "$L/02-pf-after.out"
  cat "$L/02-a-to-pf.out"

  echo "=== 2A.4: tenant-a deletes hjpf and hjb; does RAR[0] stay pointed at vf0? ==="
  M3=$(dmesg_mark)
  qvm-run --no-gui -p -u root tenant-a 'ip link del hjpf; ip link del hjb; sleep 1' 2>&1
  snap "phase2a-after-a-deletes-hjpf"
  dmesg_since "$M3"

  echo "=== 2A.5: tenant-a TX spoof (forged src MAC, VLAN 99) and guest primary MAC/VLAN change ==="
  gfr tenant-b sniff 14 B-SPOOF-DEFAULT > "$L/02-b-spoof-def.out" 2>&1 &
  PB2=$!
  sleep 4
  gfr tenant-a send "$MAC_B" "$MAC_PF" SPOOF-SRC-PF
  gfr tenant-a send "$MAC_B" 02:de:ad:be:ef:01 SPOOF-SRC-FORGED
  gfr tenant-a send ff:ff:ff:ff:ff:ff own SPOOF-VLAN99 99
  wait "$PB2" || true
  cat "$L/02-b-spoof-def.out"

  M4=$(dmesg_mark)
  qvm-run --no-gui -p -u root tenant-a 'bash -s' <<'G_A2' 2>&1
IF=$(for d in /sys/class/net/*; do [ -L "$d/device/driver" ] && [ "$(basename "$(readlink "$d/device/driver")")" = igbvf ] && basename "$d"; done | head -1)
ip link set "$IF" down
ip link set "$IF" address 02:41:ff:00:00:99 && echo "default-policy primary MAC change: ALLOWED" || echo "default-policy primary MAC change: DENIED"
ip link set "$IF" up
ip link add link "$IF" name v99 type vlan id 99 && ip link set v99 up && echo "default-policy VLAN 99 add: ALLOWED" || echo "default-policy VLAN 99 add: DENIED"
sleep 1
ip link del v99 2>/dev/null || true
G_A2
  dmesg_since "$M4"
} > "$LOG2" 2>&1

{
  hdr
  echo "=== 03-pciback-config-reset start ==="
  if [ -w /sys/kernel/debug/dynamic_debug/control ]; then
    echo 'module xen_pciback +p' > /sys/kernel/debug/dynamic_debug/control 2>&1 || true
  fi
  echo "=== dom0 VF0 PCIe caps & reset_method ==="
  lspci -vvvs "$VF0"
  echo "reset_method: $(cat /sys/bus/pci/devices/$VF0/reset_method 2>&1)"

  echo "=== PHASE 3A: HVM tenant-a permissive=False ==="
  echo "xl pci-list tenant-a:"; xl pci-list tenant-a
  echo "pciback permissive: $(cat /sys/bus/pci/drivers/pciback/permissive 2>&1)"
  echo "dom0 VF0 config before guest writes:"
  lspci -xxx -s "$VF0" | head -18
  M1=$(dmesg_mark)
  gpy tenant-a $U/g_cfg.py
  echo "dom0 VF0 config after guest writes:"
  lspci -xxx -s "$VF0" | head -18
  echo "dom0 dmesg during 3A (writes/warns):"
  dmesg_since "$M1" | grep -v 'xen-pciback: read '
  echo "stubdom log tail:"
  grep -iE 'xen_pt|pci|01:10|flr|devctl|msix|warn|err' /var/log/xen/console/guest-tenant-a-dm.log 2>&1 | tail -30

  echo "=== PHASE 3D-1: PV tenant-b direct xen-pciback permissive=False ==="
  echo "xl pci-list tenant-b:"; xl pci-list tenant-b
  echo "pciback permissive: $(cat /sys/bus/pci/drivers/pciback/permissive 2>&1)"
  echo "dom0 VF1 config before PV guest writes:"
  lspci -xxx -s "$VF1" | head -18
  M2=$(dmesg_mark)
  gpy tenant-b $U/g_cfg.py
  echo "dom0 VF1 config after PV guest writes:"
  lspci -xxx -s "$VF1" | head -18
  echo "dom0 dmesg during 3D-1 (PV permissive=False, writes/warns):"
  dmesg_since "$M2" | grep -v 'xen-pciback: read '

  M3=$(dmesg_mark)
  stop_qube tenant-a
  stop_qube tenant-b
  echo "dom0 dmesg on tenant-a/tenant-b stop (pciback FLR):"
  dmesg_since "$M3" | grep -v 'xen-pciback: read '

  echo "=== PHASE 3B: dom0 sysfs VF0 reset ==="
  M4=$(dmesg_mark)
  echo 1 > "/sys/bus/pci/devices/$VF0/reset" 2>&1
  echo "sysfs reset rc=$?"
  sleep 1
  dmesg_since "$M4" | grep -v 'xen-pciback: read '

  echo "=== PHASE 3E: sriov_numvfs=0 while VF0 is bound to pciback (PCI_DEV_FLAGS_ASSIGNED) ==="
  echo "VF0 driver: $(basename "$(readlink /sys/bus/pci/devices/$VF0/driver 2>/dev/null)" 2>/dev/null || echo none)"
  M5=$(dmesg_mark)
  echo 0 > "/sys/bus/pci/devices/$PF/sriov_numvfs" 2>&1
  echo "sriov_numvfs=0 rc=$? sriov_numvfs_now=$(cat /sys/bus/pci/devices/$PF/sriov_numvfs)"
  dmesg_since "$M5" | grep -v 'xen-pciback: read '
} > "$LOG3" 2>&1

{
  if [ -w /sys/kernel/debug/dynamic_debug/control ]; then
    echo 'module xen_pciback -p' > /sys/kernel/debug/dynamic_debug/control 2>&1 || true
  fi
  echo "=== PHASE 2B: Explicit PF policy (fixed MAC, distinct VLANs 10/20, spoofchk on, trust off) ==="
  ip link set "$PFIF" down
  sleep 1
  ip link set "$PFIF" up
  sleep 1
  snap "phase2b-after-pf-link-bounce"

  reset_sriov_pf
  PFIF=$(pfif)
  snap "phase2b-after-sriov-reset"

  ip link set "$PFIF" vf 0 mac 02:41:00:00:00:10 vlan 10 spoofchk on trust off
  ip link set "$PFIF" vf 1 mac 02:41:00:00:00:20 vlan 20 spoofchk on trust off
  snap "phase2b-after-policy-set"

  qvm-prefs tenant-a virt_mode pv
  qvm-prefs tenant-a kernelopts ''
  start_qube tenant-a || echo "WARN: tenant-a start failed"
  start_qube tenant-b || echo "WARN: tenant-b start failed"

  qvm-run --no-gui -p -u root tenant-a 'IF=$(for d in /sys/class/net/*; do [ -L "$d/device/driver" ] && [ "$(basename "$(readlink "$d/device/driver")")" = igbvf ] && basename "$d"; done | head -1); ip link set "$IF" up; sleep 1; echo "A MAC=$(cat /sys/class/net/$IF/address)"' 2>&1
  qvm-run --no-gui -p -u root tenant-b 'IF=$(for d in /sys/class/net/*; do [ -L "$d/device/driver" ] && [ "$(basename "$(readlink "$d/device/driver")")" = igbvf ] && basename "$d"; done | head -1); ip link set "$IF" up; sleep 1; echo "B MAC=$(cat /sys/class/net/$IF/address)"' 2>&1
  snap "phase2b-both-up"

  M6=$(dmesg_mark)
  echo "=== 2B.1: tenant-a attempts primary MAC change, macvlan hijack (B and PF), and VLAN 20 ==="
  qvm-run --no-gui -p -u root tenant-a "bash -s $MAC_PF" <<'G_A3' 2>&1
MAC_PF=$1
IF=$(for d in /sys/class/net/*; do [ -L "$d/device/driver" ] && [ "$(basename "$(readlink "$d/device/driver")")" = igbvf ] && basename "$d"; done | head -1)
ip link set "$IF" down
ip link set "$IF" address 02:41:ff:00:00:99 2>&1 && echo "policy primary MAC change: ALLOWED" || echo "policy primary MAC change: DENIED"
ip link set "$IF" up
ip link add link "$IF" name hjb address 02:41:00:00:00:20 type macvlan mode private && ip link set hjb up 2>&1
ip link add link "$IF" name hjpf address "$MAC_PF" type macvlan mode private && ip link set hjpf up 2>&1
ip link add link "$IF" name v20 type vlan id 20 && ip link set v20 up 2>&1
sleep 1
echo "A current MAC=$(cat /sys/class/net/$IF/address)"
ip link del hjb 2>/dev/null || true
ip link del hjpf 2>/dev/null || true
ip link del v20 2>/dev/null || true
G_A3
  snap "phase2b-after-a-attempts"
  echo "=== dmesg after 2B.1 attempts ==="
  dmesg_since "$M6"

  echo "=== 2B.2: Cross-VLAN isolation (tenant-a VLAN 10 -> tenant-b VLAN 20) + authorized VLAN controls ==="
  gfr tenant-b sniff 16 B-POLICY-ISOL > "$L/02-b-policy-isol.out" 2>&1 &
  PB3=$!
  gfr tenant-a sniff 16 A-POLICY-CTRL > "$L/02-a-policy-ctrl.out" 2>&1 &
  PA3=$!
  sleep 4
  gfr tenant-a send 02:41:00:00:00:20 own A-TO-B-UNTAG
  gfr tenant-a send 02:41:00:00:00:20 own A-TO-B-VLAN20 20
  gfr tenant-a send ff:ff:ff:ff:ff:ff own A-BCAST-VLAN20 20
  dfr send 02:41:00:00:00:10 own CTRL-PF-TO-A-VLAN10 10
  dfr send 02:41:00:00:00:20 own CTRL-PF-TO-B-VLAN20 20
  wait "$PB3" "$PA3" || true
  cat "$L/02-a-policy-ctrl.out"
  cat "$L/02-b-policy-isol.out"

  stop_qube tenant-a
  stop_qube tenant-b
  ip link set "$PFIF" vf 0 vlan 0
  ip link set "$PFIF" vf 1 vlan 0
  echo "=== 02-spoof-and-policy done ==="
} >> "$LOG2" 2>&1

{
  if [ -w /sys/kernel/debug/dynamic_debug/control ]; then
    echo 'module xen_pciback +p' > /sys/kernel/debug/dynamic_debug/control 2>&1 || true
  fi
  echo "=== PHASE 3D-2: PV tenant-b direct xen-pciback permissive=True ==="
  qvm-pci unassign tenant-b "$P_VF1" 2>&1 || true
  qvm-pci assign --required -o permissive=True tenant-b "$P_VF1"
  if start_qube tenant-b; then
    echo "xl pci-list tenant-b:"; xl pci-list tenant-b
    echo "pciback permissive: $(cat /sys/bus/pci/drivers/pciback/permissive 2>&1)"
    echo "dom0 VF1 config before PV permissive=True writes:"
    lspci -xxx -s "$VF1" | head -18
    M7=$(dmesg_mark)
    gpy tenant-b $U/g_cfg.py
    echo "dom0 VF1 config after PV permissive=True writes:"
    lspci -xxx -s "$VF1" | head -18
    echo "dom0 dmesg during 3D-2 (PV permissive=True, writes/warns):"
    dmesg_since "$M7" | grep -v 'xen-pciback: read '
    stop_qube tenant-b
  fi

  echo "=== PHASE 3F: shipped 85-admin-backup-restore.policy check (real dom0 qrexec policy engine) ==="
  ls -la /etc/qubes/policy.d/*backup* /usr/share/qubes/policy.d/*backup* 2>&1 || true
  cat /etc/qubes/policy.d/85-admin-backup-restore.policy 2>&1 || cat /usr/share/qubes/policy.d/85-admin-backup-restore.policy 2>&1 || true
  python3 - <<'PY' 2>&1
import qrexec.policy.parser as qp
policy = qp.FilePolicy()
sys_info = {
    "domains": {
        "dom0": {"tags": [], "type": "AdminVM", "default_dispvm": None, "template_for_dispvms": False},
        "restore-mgmt": {"tags": ["backup-restore-mgmt"], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False},
        "restored-dvm": {"tags": ["backup-restore-in-progress"], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False},
    }
}
for svc, arg in [
    ("admin.vm.feature.Set", "sriov-pool"),
    ("admin.vm.property.Set", "template_for_dispvms"),
    ("admin.vm.device.pci.Assign", "dom0+00_03.0-00_10.0+0x8086:0x10ca::p020000"),
    ("admin.vm.device.pci.Attach", "dom0+00_03.0-00_10.0+0x8086:0x10ca::p020000"),
]:
    req = qp.Request(svc, f"+{arg}", "restore-mgmt", "restored-dvm", system_info=sys_info)
    try:
        res = policy.evaluate(req)
        print(f"POLICY {svc}+{arg}: {type(res).__name__} rule={res.rule} file={res.rule.filepath}:{res.rule.lineno}")
    except Exception as e:
        print(f"POLICY {svc}+{arg}: {type(e).__name__}: {e}")
PY

  echo "=== cleanup throwaway qubes ==="
  for q in tenant-a tenant-b; do
    qvm-remove -f "$q" 2>&1 || true
  done
  echo "=== 03-pciback-config-reset done ==="
} >> "$LOG3" 2>&1
